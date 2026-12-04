import AVFoundation
import AudioToolbox
import Foundation

/// Обрабатывает звук, который пишется в видео: убирает низкочастотный гул
/// и приглушает тихий шум между словами.
///
/// Работает прямо с буферами `AVCaptureAudioDataOutput`, поэтому не требует
/// сети и сторонних библиотек. Обработка допустима для форматов PCM
/// (Float32 или Int16); для других форматов буфер возвращается без изменений.
final class AudioNoiseProcessor {

    private struct Profile {
        /// Частота среза ВЧ-фильтра: ниже неё сигнал (гул, ветер) ослабляется.
        let highPassHz: Double
        /// Порог, ниже которого начинается приглушение, дБFS.
        let thresholdDB: Float
        /// Максимальное ослабление тихого сигнала, дБ.
        let floorDB: Float
        /// Линейное усиление после шумоподавления.
        let outputGain: Float
        /// Насколько резко сигнал ниже порога уходит вниз.
        let expansion: Float
        /// Скорость реакции конверта на рост и спад уровня.
        let envelopeAttackSeconds: Double
        let envelopeReleaseSeconds: Double
        /// Скорость закрытия и открытия «вентиля».
        let closeSeconds: Double
        let openSeconds: Double

        init?(mode: AudioNoiseSuppression) {
            switch mode {
            case .off:
                return nil
            case .ai:
                return nil
            case .system:
                // Apple убирает фон на уровне аудиосессии; здесь компенсируем
                // возможное снижение уровня и ограничиваем пики.
                self.init(highPassHz: 1,
                          thresholdDB: -120,
                          floorDB: 0,
                          outputGain: 1.4,
                          expansion: 1,
                          envelopeAttackSeconds: 0.012,
                          envelopeReleaseSeconds: 0.16,
                          closeSeconds: 0.025,
                          openSeconds: 0.008)
            case .soft:
                // Сбалансированный профиль: срезает низкий гул транспорта
                // и заметнее приглушает фон в паузах, не закрывая речь.
                self.init(highPassHz: 130,
                          thresholdDB: -40,
                          floorDB: -14,
                          outputGain: 1,
                          expansion: 2.4,
                          envelopeAttackSeconds: 0.012,
                          envelopeReleaseSeconds: 0.16,
                          closeSeconds: 0.025,
                          openSeconds: 0.008)
            case .strong:
                // Более заметно убирает низкочастотный транспортный шум
                // и фон между фразами; часть низкого тембра голоса теряется.
                self.init(highPassHz: 170,
                          thresholdDB: -34,
                          floorDB: -22,
                          outputGain: 1,
                          expansion: 3,
                          envelopeAttackSeconds: 0.008,
                          envelopeReleaseSeconds: 0.16,
                          closeSeconds: 0.018,
                          openSeconds: 0.005)
            }
        }

        init(highPassHz: Double,
             thresholdDB: Float,
             floorDB: Float,
             outputGain: Float,
             expansion: Float,
             envelopeAttackSeconds: Double,
             envelopeReleaseSeconds: Double,
             closeSeconds: Double,
             openSeconds: Double) {
            self.highPassHz = highPassHz
            self.thresholdDB = thresholdDB
            self.floorDB = floorDB
            self.outputGain = outputGain
            self.expansion = expansion
            self.envelopeAttackSeconds = envelopeAttackSeconds
            self.envelopeReleaseSeconds = envelopeReleaseSeconds
            self.closeSeconds = closeSeconds
            self.openSeconds = openSeconds
        }
    }

    private let profile: Profile

    private var isConfigured = false
    private var isSupportedFormat = true
    private var isFloatFormat = true
    private var bytesPerSample = 4
    private var channelCount = 1

    private var highPassAlpha = 0.0
    private var envelopeAttack = Float(0)
    private var envelopeRelease = Float(0)
    private var closeCoefficient = Float(0)
    private var openCoefficient = Float(0)
    private var threshold = Float(0)
    private var floorGain = Float(0)

    private var highPassPrevX: [Double] = []
    private var highPassPrevY: [Double] = []
    private var envelope: [Float] = []
    private var currentGain: [Float] = []

    /// Возвращает обработчик только для режимов с собственной обработкой.
    static func make(mode: AudioNoiseSuppression) -> AudioNoiseProcessor? {
        guard let profile = Profile(mode: mode) else { return nil }
        return AudioNoiseProcessor(profile: profile)
    }

    private init(profile: Profile) {
        self.profile = profile
    }

    /// Обрабатывает буфер на месте. Вызывать последовательно из одной очереди.
    func process(_ sampleBuffer: CMSampleBuffer) {
        guard let formatDescription = CMSampleBufferGetFormatDescription(sampleBuffer),
              let description = CMAudioFormatDescriptionGetStreamBasicDescription(formatDescription)
        else { return }

        let asbd = description.pointee
        guard asbd.mFormatID == kAudioFormatLinearPCM else { return }
        configureIfNeeded(asbd)
        guard isConfigured, isSupportedFormat else { return }

        var sizeNeeded = 0
        CMSampleBufferGetAudioBufferListWithRetainedBlockBuffer(
            sampleBuffer,
            bufferListSizeNeededOut: &sizeNeeded,
            bufferListOut: nil,
            bufferListSize: 0,
            blockBufferAllocator: kCFAllocatorDefault,
            blockBufferMemoryAllocator: kCFAllocatorDefault,
            flags: kCMSampleBufferFlag_AudioBufferList_Assure16ByteAlignment,
            blockBufferOut: nil
        )
        guard sizeNeeded > 0 else { return }

        let byteCount = max(sizeNeeded, MemoryLayout<AudioBufferList>.size)
        let rawPointer = UnsafeMutableRawPointer.allocate(byteCount: byteCount, alignment: 16)
        defer { rawPointer.deallocate() }
        let listPointer = rawPointer.assumingMemoryBound(to: AudioBufferList.self)

        var blockBuffer: CMBlockBuffer?
        let status = CMSampleBufferGetAudioBufferListWithRetainedBlockBuffer(
            sampleBuffer,
            bufferListSizeNeededOut: nil,
            bufferListOut: listPointer,
            bufferListSize: byteCount,
            blockBufferAllocator: kCFAllocatorDefault,
            blockBufferMemoryAllocator: kCFAllocatorDefault,
            flags: kCMSampleBufferFlag_AudioBufferList_Assure16ByteAlignment,
            blockBufferOut: &blockBuffer
        )
        guard status == noErr else { return }
        // Блок буфера держит память аудиоданных до конца обработки.
        withExtendedLifetime(blockBuffer) {
            let buffers = UnsafeMutableAudioBufferListPointer(listPointer)
            for bufferIndex in 0..<buffers.count {
                let buffer = buffers[bufferIndex]
                guard let data = buffer.mData else { continue }
                let channels = Int(buffer.mNumberChannels)
                guard channels > 0 else { continue }
                let bytesPerFrame = channels * bytesPerSample
                let frameCount = Int(buffer.mDataByteSize) / bytesPerFrame
                guard frameCount > 0 else { continue }

                if isFloatFormat {
                    let samples = data.assumingMemoryBound(to: Float.self)
                    processFloatSamples(samples,
                                        frameCount: frameCount,
                                        bufferIndex: bufferIndex,
                                        channelsPerBuffer: channels)
                } else {
                    let samples = data.assumingMemoryBound(to: Int16.self)
                    processInt16Samples(samples,
                                        frameCount: frameCount,
                                        bufferIndex: bufferIndex,
                                        channelsPerBuffer: channels)
                }
            }
        }
    }

    private func configureIfNeeded(_ asbd: AudioStreamBasicDescription) {
        let flags = asbd.mFormatFlags
        let formatIsFloat = (flags & kAudioFormatFlagIsFloat) != 0
        let bits = Int(asbd.mBitsPerChannel)
        let sampleRate = asbd.mSampleRate
        let channels = Int(asbd.mChannelsPerFrame)

        let supported = sampleRate > 0 && channels > 0 &&
            (formatIsFloat ? bits == 32 : bits == 16)

        if isConfigured,
           supported == isSupportedFormat,
           formatIsFloat == isFloatFormat,
           bits == bytesPerSample * 8,
           channels == channelCount,
           abs(sampleRate - configuredSampleRate) < 1 {
            return
        }

        configuredSampleRate = sampleRate
        channelCount = max(channels, 1)
        isFloatFormat = formatIsFloat
        bytesPerSample = bits / 8
        isSupportedFormat = supported
        isConfigured = true
        guard supported else { return }

        let dt = 1.0 / sampleRate
        let rc = 1.0 / (2 * Double.pi * profile.highPassHz)
        highPassAlpha = rc / (rc + dt)
        envelopeAttack = Float(1 - exp(-dt / profile.envelopeAttackSeconds))
        envelopeRelease = Float(1 - exp(-dt / profile.envelopeReleaseSeconds))
        closeCoefficient = Float(1 - exp(-dt / profile.closeSeconds))
        openCoefficient = Float(1 - exp(-dt / profile.openSeconds))
        threshold = powf(10, profile.thresholdDB / 20)
        floorGain = powf(10, profile.floorDB / 20)

        let stateCount = max(channelCount, 2)
        highPassPrevX = [Double](repeating: 0, count: stateCount)
        highPassPrevY = [Double](repeating: 0, count: stateCount)
        envelope = [Float](repeating: 0, count: stateCount)
        currentGain = [Float](repeating: 1, count: stateCount)
    }

    private var configuredSampleRate = 0.0

    private func stateIndex(bufferIndex: Int, channel: Int, channelsPerBuffer: Int) -> Int {
        let index = bufferIndex * max(channelsPerBuffer, 1) + channel
        return min(index, highPassPrevX.count - 1)
    }

    private func processFloatSamples(_ samples: UnsafeMutablePointer<Float>,
                                     frameCount: Int,
                                     bufferIndex: Int,
                                     channelsPerBuffer: Int) {
        if channelsPerBuffer == 1 {
            let state = stateIndex(bufferIndex: bufferIndex, channel: 0, channelsPerBuffer: 1)
            for frame in 0..<frameCount {
                samples[frame] = processSample(samples[frame], stateIndex: state)
            }
            return
        }
        for frame in 0..<frameCount {
            let base = frame * channelsPerBuffer
            for channel in 0..<channelsPerBuffer {
                let state = stateIndex(bufferIndex: bufferIndex,
                                       channel: channel,
                                       channelsPerBuffer: channelsPerBuffer)
                samples[base + channel] = processSample(samples[base + channel], stateIndex: state)
            }
        }
    }

    private func processInt16Samples(_ samples: UnsafeMutablePointer<Int16>,
                                     frameCount: Int,
                                     bufferIndex: Int,
                                     channelsPerBuffer: Int) {
        let scale = Float(1.0 / 32768.0)
        if channelsPerBuffer == 1 {
            let state = stateIndex(bufferIndex: bufferIndex, channel: 0, channelsPerBuffer: 1)
            for frame in 0..<frameCount {
                let value = Float(samples[frame]) * scale
                let processed = processSample(value, stateIndex: state)
                samples[frame] = Int16(max(-1, min(1, processed)) * 32767)
            }
            return
        }
        for frame in 0..<frameCount {
            let base = frame * channelsPerBuffer
            for channel in 0..<channelsPerBuffer {
                let state = stateIndex(bufferIndex: bufferIndex,
                                       channel: channel,
                                       channelsPerBuffer: channelsPerBuffer)
                let value = Float(samples[base + channel]) * scale
                let processed = processSample(value, stateIndex: state)
                samples[base + channel] = Int16(max(-1, min(1, processed)) * 32767)
            }
        }
    }

    private func processSample(_ input: Float, stateIndex index: Int) -> Float {
        let previousX = highPassPrevX[index]
        let previousY = highPassPrevY[index]
        let filtered = Float(highPassAlpha * (previousY + Double(input) - previousX))
        highPassPrevX[index] = Double(input)
        highPassPrevY[index] = Double(filtered)

        let magnitude = abs(filtered)
        let envelopeCoefficient = magnitude > envelope[index] ? envelopeAttack : envelopeRelease
        envelope[index] += (magnitude - envelope[index]) * envelopeCoefficient

        let target: Float
        if envelope[index] >= threshold {
            target = 1
        } else {
            let ratio = envelope[index] / max(threshold, 0.000_001)
            target = max(floorGain, powf(ratio, profile.expansion))
        }
        let gainCoefficient = target < currentGain[index] ? closeCoefficient : openCoefficient
        currentGain[index] += (target - currentGain[index]) * gainCoefficient

        let output = filtered * currentGain[index] * profile.outputGain
        let outputMagnitude = abs(output)
        let limiterThreshold: Float = 0.85
        let limiterRange: Float = 0.14
        guard profile.outputGain > 1, outputMagnitude > limiterThreshold else { return output }
        let limiterCurve = Float(exp(-Double(outputMagnitude - limiterThreshold)
                                      / Double(limiterRange)))
        let limitedMagnitude: Float = limiterThreshold + limiterRange * (1.0 - limiterCurve)
        return output < 0 ? -limitedMagnitude : limitedMagnitude
    }
}

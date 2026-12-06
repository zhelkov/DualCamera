import AVFoundation
import DeepFilterNetCoreML
import Foundation

enum DeepFilterNetAudioPostProcessor {
    private static let sampleRate = 48_000
    private static let hopSize = 480

    static func process(videoURL: URL, aiMix: Float) async throws -> URL {
        let streamer = try await DeepFilterNetCoreMLStreamer.load(
            configuration: .init(
                variant: .deepFilterNet3,
                source: .bundle(Bundle.main, subdirectory: "DeepFilterNetModels")
            )
        )
        let asset = AVURLAsset(url: videoURL)
        guard let sourceAudio = try await asset.loadTracks(withMediaType: .audio).first else {
            throw ProcessingError.audioTrackMissing
        }

        let audioURL = Self.temporaryURL(extension: "caf")
        do {
            try enhanceAudioTrack(from: asset,
                                  track: sourceAudio,
                                  using: streamer,
                                  aiMix: aiMix,
                                  to: audioURL)
            let resultURL = try await replaceAudio(in: videoURL, with: audioURL, asset: asset)
            try? FileManager.default.removeItem(at: videoURL)
            try? FileManager.default.removeItem(at: audioURL)
            return resultURL
        } catch {
            try? FileManager.default.removeItem(at: audioURL)
            throw error
        }
    }

    private static func enhanceAudioTrack(from asset: AVAsset,
                                          track: AVAssetTrack,
                                          using streamer: DeepFilterNetCoreMLStreamer,
                                          aiMix: Float,
                                          to url: URL) throws {
        let reader = try AVAssetReader(asset: asset)
        let output = AVAssetReaderTrackOutput(track: track, outputSettings: [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVSampleRateKey: sampleRate,
            AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 32,
            AVLinearPCMIsFloatKey: true,
            AVLinearPCMIsNonInterleaved: false
        ])
        output.alwaysCopiesSampleData = false
        guard reader.canAdd(output) else { throw ProcessingError.readerOutputUnavailable }
        reader.add(output)
        guard reader.startReading() else {
            throw reader.error ?? ProcessingError.readerStartFailed
        }

        guard let format = AVAudioFormat(commonFormat: .pcmFormatFloat32,
                                         sampleRate: Double(sampleRate),
                                         channels: 1,
                                         interleaved: true) else {
            throw ProcessingError.outputBufferUnavailable
        }
        let file = try AVAudioFile(forWriting: url,
                                   settings: format.settings,
                                   commonFormat: .pcmFormatFloat32,
                                   interleaved: true)
        var pendingInput = [Float]()
        var pendingDry = [Float]()
        var pendingWet = [Float]()
        var inputSampleCount = 0
        var outputSampleCount = 0

        func queueOutput(_ samples: [Float]) throws {
            pendingWet.append(contentsOf: samples)
            let pairableCount = min(pendingDry.count, pendingWet.count)
            let safeCount = max(0, pairableCount - 8_192)
            if safeCount > 0 {
                let mixedSamples = mix(pendingDry,
                                       with: pendingWet,
                                       count: safeCount,
                                       aiMix: aiMix)
                try writeMonoAudio(mixedSamples,
                                   range: 0..<safeCount,
                                   to: file,
                                   format: format)
                pendingDry.removeFirst(safeCount)
                pendingWet.removeFirst(safeCount)
                outputSampleCount += safeCount
            }
        }

        while let sampleBuffer = output.copyNextSampleBuffer() {
            let samples = try extractSamples(from: sampleBuffer)
            inputSampleCount += samples.count
            pendingInput.append(contentsOf: samples)
            pendingDry.append(contentsOf: samples)
            while pendingInput.count >= hopSize {
                let hop = Array(pendingInput.prefix(hopSize))
                pendingInput.removeFirst(hopSize)
                try queueOutput(streamer.processHop(hop))
            }
        }
        guard reader.status == .completed else {
            throw reader.error ?? ProcessingError.readerFailed
        }
        guard inputSampleCount > 0 else { throw ProcessingError.audioSamplesMissing }
        if !pendingInput.isEmpty {
            var finalHop = [Float](repeating: 0, count: hopSize)
            finalHop.replaceSubrange(0..<pendingInput.count, with: pendingInput)
            try queueOutput(streamer.processHop(finalHop))
        }
        try queueOutput(streamer.flush())

        let remainingCount = inputSampleCount - outputSampleCount
        guard remainingCount >= 0, pendingDry.count >= remainingCount else {
            throw ProcessingError.outputLengthMismatch
        }
        if pendingWet.count < remainingCount {
            pendingWet.append(contentsOf: repeatElement(0, count: remainingCount - pendingWet.count))
        }
        try writeMonoAudio(mix(pendingDry,
                               with: pendingWet,
                               count: remainingCount,
                               aiMix: aiMix),
                           range: 0..<remainingCount,
                           to: file,
                           format: format)
    }

    private static func mix(_ dry: [Float],
                            with wet: [Float],
                            count: Int,
                            aiMix: Float) -> [Float] {
        let mix = min(max(aiMix, 0), 1)
        let dryMix = 1 - mix
        return (0..<count).map { dry[$0] * dryMix + wet[$0] * mix }
    }

    private static func extractSamples(from sampleBuffer: CMSampleBuffer) throws -> [Float] {
        guard let formatDescription = CMSampleBufferGetFormatDescription(sampleBuffer),
              let streamDescription = CMAudioFormatDescriptionGetStreamBasicDescription(formatDescription)
        else {
            throw ProcessingError.invalidAudioFormat
        }
        let format = streamDescription.pointee
        guard format.mFormatID == kAudioFormatLinearPCM,
              abs(format.mSampleRate - Double(sampleRate)) < 1,
              format.mChannelsPerFrame == 1,
              format.mBitsPerChannel == 32,
              format.mFormatFlags & kAudioFormatFlagIsFloat != 0
        else {
            throw ProcessingError.invalidAudioFormat
        }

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
        guard sizeNeeded > 0 else { return [] }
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
        guard status == noErr else { throw ProcessingError.audioBufferUnavailable(status) }
        return try withExtendedLifetime(blockBuffer) {
            let buffers = UnsafeMutableAudioBufferListPointer(listPointer)
            guard buffers.count == 1,
                  let data = buffers[0].mData,
                  buffers[0].mNumberChannels == 1
            else {
                throw ProcessingError.invalidAudioFormat
            }
            let count = Int(buffers[0].mDataByteSize) / MemoryLayout<Float>.size
            let pointer = data.assumingMemoryBound(to: Float.self)
            return Array(UnsafeBufferPointer(start: pointer, count: count))
        }
    }

    private static func writeMonoAudio(_ samples: [Float],
                                       range: Range<Int>,
                                       to file: AVAudioFile,
                                       format: AVAudioFormat) throws {
        let chunkSize = 16_384
        var offset = range.lowerBound
        while offset < range.upperBound {
            let count = min(chunkSize, range.upperBound - offset)
            guard let buffer = AVAudioPCMBuffer(pcmFormat: format,
                                                frameCapacity: AVAudioFrameCount(count)),
                  let channelData = buffer.floatChannelData
            else {
                throw ProcessingError.outputBufferUnavailable
            }
            guard let source = samples.withUnsafeBufferPointer({ buffer in
                buffer.baseAddress?.advanced(by: offset)
            }) else {
                throw ProcessingError.outputBufferUnavailable
            }
            channelData[0].update(from: source, count: count)
            buffer.frameLength = AVAudioFrameCount(count)
            try file.write(from: buffer)
            offset += count
        }
    }

    private static func replaceAudio(in videoURL: URL,
                                     with audioURL: URL,
                                     asset: AVAsset) async throws -> URL {
        guard let videoSource = try await asset.loadTracks(withMediaType: .video).first else {
            throw ProcessingError.videoTrackMissing
        }
        let audioAsset = AVURLAsset(url: audioURL)
        guard let audioSource = try await audioAsset.loadTracks(withMediaType: .audio).first else {
            throw ProcessingError.audioTrackMissing
        }
        let duration = try await asset.load(.duration)
        let composition = AVMutableComposition()
        guard let videoTrack = composition.addMutableTrack(withMediaType: .video,
                                                           preferredTrackID: kCMPersistentTrackID_Invalid),
              let audioTrack = composition.addMutableTrack(withMediaType: .audio,
                                                           preferredTrackID: kCMPersistentTrackID_Invalid)
        else {
            throw ProcessingError.compositionTrackUnavailable
        }
        let timeRange = CMTimeRange(start: .zero, duration: duration)
        try videoTrack.insertTimeRange(timeRange, of: videoSource, at: .zero)
        videoTrack.preferredTransform = try await videoSource.load(.preferredTransform)
        let audioDuration = try await audioAsset.load(.duration)
        try audioTrack.insertTimeRange(
            CMTimeRange(start: .zero, duration: CMTimeMinimum(duration, audioDuration)),
            of: audioSource,
            at: .zero
        )

        let outputURL = temporaryURL(extension: "mov")
        guard let exporter = AVAssetExportSession(asset: composition,
                                                  presetName: AVAssetExportPresetPassthrough) else {
            throw ProcessingError.exportUnavailable
        }
        exporter.outputURL = outputURL
        exporter.outputFileType = .mov
        exporter.metadata = try await asset.load(.metadata)
        do {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                exporter.exportAsynchronously {
                    switch exporter.status {
                    case .completed:
                        continuation.resume()
                    case .failed, .cancelled:
                        continuation.resume(throwing: exporter.error ?? ProcessingError.exportFailed)
                    default:
                        continuation.resume(throwing: ProcessingError.exportFailed)
                    }
                }
            }
            return outputURL
        } catch {
            try? FileManager.default.removeItem(at: outputURL)
            throw error
        }
    }

    private static func temporaryURL(extension fileExtension: String) -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("deepfilternet-\(UUID().uuidString)")
            .appendingPathExtension(fileExtension)
    }

    private enum ProcessingError: LocalizedError {
        case audioTrackMissing
        case audioSamplesMissing
        case invalidAudioFormat
        case audioBufferUnavailable(OSStatus)
        case readerOutputUnavailable
        case readerStartFailed
        case readerFailed
        case outputBufferUnavailable
        case outputLengthMismatch
        case videoTrackMissing
        case compositionTrackUnavailable
        case exportUnavailable
        case exportFailed

        var errorDescription: String? {
            switch self {
            case .audioTrackMissing: return "В видео не найдена звуковая дорожка."
            case .audioSamplesMissing: return "Не удалось прочитать образцы звука для шумоподавления."
            case .invalidAudioFormat: return "Формат звука не удалось преобразовать для DeepFilterNet3."
            case .audioBufferUnavailable(let status): return "Не удалось прочитать буфер звука (код \(status))."
            case .readerOutputUnavailable: return "Не удалось подготовить чтение звуковой дорожки."
            case .readerStartFailed: return "Не удалось запустить чтение звуковой дорожки."
            case .readerFailed: return "Ошибка чтения звуковой дорожки."
            case .outputBufferUnavailable: return "Не удалось подготовить выходной аудиобуфер."
            case .outputLengthMismatch: return "Длина обработанного звука не совпала с исходной записью."
            case .videoTrackMissing: return "В итоговом видео не найдена видеодорожка."
            case .compositionTrackUnavailable: return "Не удалось подготовить дорожки итогового видео."
            case .exportUnavailable: return "Не удалось создать экспорт обработанного видео."
            case .exportFailed: return "Не удалось сохранить видео с обработанным звуком."
            }
        }
    }
}

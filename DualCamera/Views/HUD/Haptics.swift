import AudioToolbox
import AVFoundation
import CoreHaptics
import UIKit

/// Тактильная отдача.
///
/// Почему так сложно: на iPhone мотор тактильной отдачи висит на том же
/// аудиотракте, что и запись, поэтому активный режим `.playAndRecord`
/// глушит сразу все способы — Core Haptics, генераторы UIKit и системную
/// вибрацию. Поэтому перед запуском движка мы освобождаем аудиосессию,
/// если сейчас никто не пишет видео.
enum Haptics {
    /// Можно ли освободить аудиосессию: false, пока идёт запись.
    static var audioCanBeReleased = true

    private static let lightGenerator = UIImpactFeedbackGenerator(style: .light)
    private static let mediumGenerator = UIImpactFeedbackGenerator(style: .medium)
    private static var engine: CHHapticEngine?

    static var supportsHaptics: Bool {
        CHHapticEngine.capabilitiesForHardware().supportsHaptics
    }

    // MARK: - Подготовка

    static func prepare() {
        lightGenerator.prepare()
        mediumGenerator.prepare()
        _ = ensureEngineReady()
    }

    /// Запись включила аудиосессию `.playAndRecord` — движок мог замолчать.
    /// Пересоздаём его уже в новом аудиоокружении.
    static func audioSessionDidChange() {
        engine = nil
        _ = ensureEngineReady()
    }

    /// Освобождает аудиосессию, если запись не идёт. Возвращает true,
    /// если освобождение удалось.
    @discardableResult
    private static func releaseAudioIfPossible() -> Bool {
        guard audioCanBeReleased else { return false }
        do {
            // Повторное освобождение безопасно и для уже свободной сессии.
            try AVAudioSession.sharedInstance().setActive(false,
                                                          options: .notifyOthersOnDeactivation)
        } catch {
            return false
        }
        // После смены аудиоокружения старый движок может остаться глухим,
        // поэтому пересоздаём его.
        engine = nil
        return true
    }

    private static func ensureEngineReady() -> Bool {
        releaseAudioIfPossible()
        guard engine == nil else { return true }
        guard supportsHaptics else { return false }
        do {
            let newEngine = try CHHapticEngine()
            newEngine.playsHapticsOnly = true
            newEngine.isAutoShutdownEnabled = false
            newEngine.stoppedHandler = { _ in
                engine = nil
            }
            newEngine.resetHandler = { [weak newEngine] in
                try? newEngine?.start()
            }
            try newEngine.start()
            engine = newEngine
            return true
        } catch {
            engine = nil
            return false
        }
    }

    // MARK: - Публичные отклики

    /// Отклик на обычное действие: короткий одиночный «тик».
    static func selection() {
        tick(intensity: 0.9, sharpness: 0.5)
    }

    /// Отклик на значимое действие: чуть плотнее.
    static func impact() {
        tick(intensity: 1.0, sharpness: 0.7)
    }

    private static func tick(intensity: Float, sharpness: Float) {
        // Во время записи активна аудиосессия, и Core Haptics обычно молчит.
        // Поэтому пробуем оба пути: движок и системный тактильный отклик.
        if !audioCanBeReleased {
            _ = playTransientCoreHaptics(intensity: intensity, sharpness: sharpness)
            playSystemHapticTick(strong: intensity >= 0.95)
            return
        }
        if playTransientCoreHaptics(intensity: intensity, sharpness: sharpness) {
            return
        }
        if intensity >= 0.95 {
            mediumGenerator.impactOccurred(intensity: CGFloat(intensity))
            mediumGenerator.prepare()
        } else {
            lightGenerator.impactOccurred(intensity: CGFloat(intensity))
            lightGenerator.prepare()
        }
    }

    private static func playTransientCoreHaptics(intensity: Float, sharpness: Float) -> Bool {
        guard ensureEngineReady(), let engine else { return false }
        let event = CHHapticEvent(eventType: .hapticTransient,
                                  parameters: [
                                    CHHapticEventParameter(parameterID: .hapticIntensity,
                                                           value: intensity),
                                    CHHapticEventParameter(parameterID: .hapticSharpness,
                                                           value: sharpness)
                                  ],
                                  relativeTime: 0)
        do {
            let pattern = try CHHapticPattern(events: [event], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
            return true
        } catch {
            Haptics.engine = nil
            return false
        }
    }

    /// Короткий системный тактильный отклик (звуки 1519/1520 — только тактильные,
    /// без звука). Работают даже при активной аудиосессии записи.
    private static func playSystemHapticTick(strong: Bool) {
        let soundID: SystemSoundID = strong ? 1520 : 1519
        AudioServicesPlaySystemSound(soundID)
    }
}

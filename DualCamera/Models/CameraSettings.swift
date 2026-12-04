import Foundation
import Observation

enum CaptureAspectRatio: String, CaseIterable, Identifiable, Hashable {
    case portrait916 = "9:16"
    case fourThree = "4:3"
    case square = "1:1"

    var id: String { rawValue }

    var portraitRatio: CGFloat {
        switch self {
        case .portrait916: return 9.0 / 16.0
        case .fourThree: return 3.0 / 4.0
        case .square: return 1
        }
    }

    func ratio(isPortrait: Bool) -> CGFloat {
        isPortrait ? portraitRatio : 1 / portraitRatio
    }
}

enum VideoResolution: String, CaseIterable, Identifiable, Hashable {
    case p720 = "720p"
    case p1080 = "1080p"
    case uhd4k = "4K"

    var id: String { rawValue }

    var longEdge: CGFloat {
        switch self {
        case .p720: return 1280
        case .p1080: return 1920
        case .uhd4k: return 3840
        }
    }

    var shortEdge: CGFloat { longEdge * 9 / 16 }

    var landscapeCaptureTarget: CGSize {
        CGSize(width: longEdge, height: longEdge * 9 / 16)
    }
}

enum VideoFrameRate: Int, CaseIterable, Identifiable, Hashable {
    case fps30 = 30
    case fps24 = 24
    case fps60 = 60

    var id: Int { rawValue }

    var title: String { "\(rawValue) FPS" }
}

enum AudioRecordingQuality: String, CaseIterable, Identifiable, Hashable {
    case aac
    case appleLossless

    var id: String { rawValue }

    var title: String {
        switch self {
        case .aac: return "AAC"
        case .appleLossless: return "Apple Lossless"
        }
    }
}

/// Подавление шума в записываемом звуке.
enum AudioNoiseSuppression: String, CaseIterable, Identifiable, Hashable {
    /// Без обработки.
    case off
    /// Встроенная обработка Apple (voice processing).
    case system
    /// Лёгкая DSP-обработка: гул, ветер, тихий фон.
    case soft
    /// Сильная DSP-обработка: шум улицы, шипение.
    case strong
    /// Локальное нейросетевое подавление шума.
    case ai

    var id: String { rawValue }

    var title: String {
        switch self {
        case .off: return "Выкл."
        case .system: return "Системное"
        case .soft: return "Мягкое"
        case .strong: return "Сильное"
        case .ai: return "ИИ"
        }
    }

    var detail: String {
        switch self {
        case .off: return "Звук записывается без обработки."
        case .system: return "Обработка Apple и усиление уровня примерно на 3 дБ; пики ограничиваются."
        case .soft: return "Срезает низкий гул транспорта и приглушает фон в паузах."
        case .strong: return "Больше срезает низкий шум транспорта; голос может стать тоньше."
        case .ai: return "DeepFilterNet3 обрабатывает готовую запись на устройстве; доступно для съёмки камер."
        }
    }

    /// Использовать системный voice processing Apple.
    var usesSystemVoiceProcessing: Bool { self == .system }

    /// Есть ли собственная обработка буферов.
    var usesProcessing: Bool { self != .off }
}

struct CameraSettingsSnapshot: Equatable {
    var aspectRatio: CaptureAspectRatio = .portrait916
    var resolution: VideoResolution = .p1080
    var frameRate: VideoFrameRate = .fps30
    var audioQuality: AudioRecordingQuality = .aac
    var noiseSuppression: AudioNoiseSuppression = .off
    var stabilizationEnabled = true
    var teleprompterEnabled = false
    var teleprompterText = ""
    var dateTimeEnabled = false
    var gridEnabled = false
    var hapticsEnabled = true

    static let defaults = Self()

    func outputSize(isPortrait: Bool) -> CGSize {
        let ratio = aspectRatio.ratio(isPortrait: isPortrait)
        let baseWidth = isPortrait ? resolution.shortEdge : resolution.longEdge
        let baseHeight = isPortrait ? resolution.longEdge : resolution.shortEdge
        let baseRatio = baseWidth / baseHeight
        let width: CGFloat
        let height: CGFloat
        if ratio < baseRatio {
            width = baseHeight * ratio
            height = baseHeight
        } else {
            width = baseWidth
            height = baseWidth / ratio
        }
        return CGSize(width: width.rounded(.down), height: height.rounded(.down))
    }
}

@Observable
final class CameraSettings {
    private enum Key {
        static let aspectRatio = "cameraSettings.aspectRatio"
        static let resolution = "cameraSettings.resolution"
        static let frameRate = "cameraSettings.frameRate"
        static let audioQuality = "cameraSettings.audioQuality"
        static let noiseSuppression = "cameraSettings.noiseSuppression"
        static let stabilization = "cameraSettings.stabilization"
        static let teleprompter = "cameraSettings.teleprompter"
        static let teleprompterText = "cameraSettings.teleprompterText"
        static let teleprompterFontSize = "cameraSettings.teleprompterFontSize"
        static let teleprompterColor = "cameraSettings.teleprompterColor"
        static let teleprompterOpacity = "cameraSettings.teleprompterOpacity"
        static let teleprompterSpeed = "cameraSettings.teleprompterSpeed"
        static let dateTime = "cameraSettings.dateTime"
        static let grid = "cameraSettings.grid"
        static let haptics = "cameraSettings.haptics"
        static let systemVibration = "cameraSettings.systemVibration"
    }

    private let defaults: UserDefaults

    var aspectRatio: CaptureAspectRatio { didSet { defaults.set(aspectRatio.rawValue, forKey: Key.aspectRatio) } }
    var resolution: VideoResolution { didSet { defaults.set(resolution.rawValue, forKey: Key.resolution) } }
    var frameRate: VideoFrameRate { didSet { defaults.set(frameRate.rawValue, forKey: Key.frameRate) } }
    var audioQuality: AudioRecordingQuality { didSet { defaults.set(audioQuality.rawValue, forKey: Key.audioQuality) } }
    var noiseSuppression: AudioNoiseSuppression { didSet { defaults.set(noiseSuppression.rawValue, forKey: Key.noiseSuppression) } }
    var stabilizationEnabled: Bool { didSet { defaults.set(stabilizationEnabled, forKey: Key.stabilization) } }
    var teleprompterEnabled: Bool { didSet { defaults.set(teleprompterEnabled, forKey: Key.teleprompter) } }
    var teleprompterText: String { didSet { defaults.set(teleprompterText, forKey: Key.teleprompterText) } }
    var teleprompterFontSize: Double { didSet { defaults.set(teleprompterFontSize, forKey: Key.teleprompterFontSize) } }
    var teleprompterColor: String { didSet { defaults.set(teleprompterColor, forKey: Key.teleprompterColor) } }
    var teleprompterOpacity: Double { didSet { defaults.set(teleprompterOpacity, forKey: Key.teleprompterOpacity) } }
    var teleprompterSpeed: Double { didSet { defaults.set(teleprompterSpeed, forKey: Key.teleprompterSpeed) } }
    var dateTimeEnabled: Bool { didSet { defaults.set(dateTimeEnabled, forKey: Key.dateTime) } }
    var gridEnabled: Bool { didSet { defaults.set(gridEnabled, forKey: Key.grid) } }
    var hapticsEnabled: Bool { didSet { defaults.set(hapticsEnabled, forKey: Key.haptics) } }
    var systemVibrationEnabled: Bool { didSet { defaults.set(systemVibrationEnabled, forKey: Key.systemVibration) } }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        aspectRatio = CaptureAspectRatio(rawValue: defaults.string(forKey: Key.aspectRatio) ?? "") ?? .portrait916
        resolution = VideoResolution(rawValue: defaults.string(forKey: Key.resolution) ?? "") ?? .p1080
        frameRate = VideoFrameRate(rawValue: defaults.integer(forKey: Key.frameRate)) ?? .fps30
        audioQuality = AudioRecordingQuality(rawValue: defaults.string(forKey: Key.audioQuality) ?? "") ?? .aac
        noiseSuppression = AudioNoiseSuppression(rawValue: defaults.string(forKey: Key.noiseSuppression) ?? "") ?? .off
        stabilizationEnabled = defaults.object(forKey: Key.stabilization) as? Bool ?? true
        teleprompterEnabled = defaults.bool(forKey: Key.teleprompter)
        teleprompterText = defaults.string(forKey: Key.teleprompterText) ?? ""
        teleprompterFontSize = defaults.object(forKey: Key.teleprompterFontSize) as? Double
            ?? Double(HUDTheme.teleprompterDefaultFontSize)
        teleprompterColor = defaults.string(forKey: Key.teleprompterColor) ?? TeleprompterColor.white.rawValue
        teleprompterOpacity = defaults.object(forKey: Key.teleprompterOpacity) as? Double
            ?? HUDTheme.teleprompterDefaultOpacity
        teleprompterSpeed = defaults.object(forKey: Key.teleprompterSpeed) as? Double
            ?? HUDTheme.teleprompterDefaultSpeed
        dateTimeEnabled = defaults.bool(forKey: Key.dateTime)
        gridEnabled = defaults.bool(forKey: Key.grid)
        hapticsEnabled = defaults.object(forKey: Key.haptics) as? Bool ?? true
        systemVibrationEnabled = defaults.object(forKey: Key.systemVibration) as? Bool ?? false
    }

    var snapshot: CameraSettingsSnapshot {
        CameraSettingsSnapshot(aspectRatio: aspectRatio,
                               resolution: resolution,
                               frameRate: frameRate,
                               audioQuality: audioQuality,
                               noiseSuppression: noiseSuppression,
                               stabilizationEnabled: stabilizationEnabled,
                               teleprompterEnabled: teleprompterEnabled,
                               teleprompterText: teleprompterText,
                               dateTimeEnabled: dateTimeEnabled,
                               gridEnabled: gridEnabled,
                               hapticsEnabled: hapticsEnabled)
    }
}

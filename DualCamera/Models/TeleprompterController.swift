import Foundation
import Observation
import SwiftUI

/// Цвет текста телесуфлёра.
enum TeleprompterColor: String, CaseIterable, Identifiable {
    case white, yellow, black, red, green, blue

    var id: String { rawValue }

    var title: String {
        switch self {
        case .white: return "Белый"
        case .yellow: return "Жёлтый"
        case .black: return "Чёрный"
        case .red: return "Красный"
        case .green: return "Зелёный"
        case .blue: return "Синий"
        }
    }

    var color: Color {
        switch self {
        case .white: return .white
        case .yellow: return HUDTheme.yellow
        case .black: return .black
        case .red: return .red
        case .green: return .green
        case .blue: return .blue
        }
    }
}

/// Состояние телесуфлёра: текст, оформление и прокрутка.
@Observable
final class TeleprompterController {
    var text = ""
    var fontSize: CGFloat = HUDTheme.teleprompterDefaultFontSize
    var color: TeleprompterColor = .white
    var opacity: Double = HUDTheme.teleprompterDefaultOpacity
    var speed: Double = HUDTheme.teleprompterDefaultSpeed
    var isPlaying = false
    /// Открыт блок ввода и редактирования текста.
    var isEditorVisible = false
    /// Нормализованный центр блока демонстрации; nil — положение по умолчанию.
    var displayCenter: CGPoint?
    /// Насколько текст уже уехал вверх, в точках.
    private(set) var offset: CGFloat = 0

    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var lastTick: Date?

    var lineHeight: CGFloat {
        fontSize * HUDTheme.teleprompterLineHeightFactor
    }

    func load(from settings: CameraSettings) {
        text = settings.teleprompterText
        fontSize = CGFloat(settings.teleprompterFontSize)
        color = TeleprompterColor(rawValue: settings.teleprompterColor) ?? .white
        opacity = min(max(settings.teleprompterOpacity,
                          HUDTheme.teleprompterMinimumOpacity),
                      HUDTheme.teleprompterMaximumOpacity)
        speed = min(max(settings.teleprompterSpeed, HUDTheme.teleprompterMinimumSpeed),
                    HUDTheme.teleprompterMaximumSpeed)
    }

    func save(to settings: CameraSettings) {
        settings.teleprompterText = text
        settings.teleprompterFontSize = Double(fontSize)
        settings.teleprompterColor = color.rawValue
        settings.teleprompterOpacity = opacity
        settings.teleprompterSpeed = speed
    }

    func togglePlayback() {
        isPlaying ? pause() : play()
    }

    func play() {
        guard !isPlaying else { return }
        isPlaying = true
        lastTick = Date()
        let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func pause() {
        isPlaying = false
        timer?.invalidate()
        timer = nil
        lastTick = nil
    }

    func resetToStart() {
        offset = 0
    }

    /// Сдвиг текста на строки: положительное значение поднимает текст вверх.
    func scroll(lines: CGFloat) {
        offset = max(0, offset + lines * lineHeight)
    }

    func adjustSpeed(points: CGFloat) {
        speed = min(max(speed + Double(points) * HUDTheme.teleprompterSpeedPerPoint,
                        HUDTheme.teleprompterMinimumSpeed),
                    HUDTheme.teleprompterMaximumSpeed)
    }

    /// Выключение телесуфлёра: останавливает прокрутку и закрывает редактор.
    func stop() {
        pause()
        isEditorVisible = false
        offset = 0
    }

    private func tick() {
        guard isPlaying, let lastTick else { return }
        let now = Date()
        let elapsed = now.timeIntervalSince(lastTick)
        self.lastTick = now
        guard elapsed > 0 else { return }
        offset += CGFloat(speed * elapsed)
    }
}

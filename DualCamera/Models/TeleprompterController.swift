import Foundation
import Observation
import SwiftUI
import UIKit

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

/// Ориентиры темпа речи для телесуфлёра.
enum TeleprompterPace: CaseIterable {
    case moderate, conversation, news, advertising, standUp

    var title: String {
        switch self {
        case .moderate: return "Умеренно"
        case .conversation: return "Разговор"
        case .news: return "Новости"
        case .advertising: return "Реклама"
        case .standUp: return "Stand-up"
        }
    }

    var wordsPerMinute: Int {
        switch self {
        case .moderate: return 110
        case .conversation: return 135
        case .news: return 155
        case .advertising: return 160
        case .standUp: return 180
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

    /// Оценка темпа чтения в словах в минуту при текущей скорости прокрутки.
    func wordsPerMinute(textWidth: CGFloat) -> Int {
        let words = wordCount
        guard words > 0, speed > 0 else { return 0 }
        let seconds = Double(textHeight(textWidth: textWidth)) / speed
        guard seconds > 0.5 else { return 0 }
        let raw = Double(words) / seconds * 60
        return Self.wordsPerMinute(rawSpeed: raw)
    }

    /// Обратная калибровка: показывает заявленный темп, а не скорректированный.
    static func wordsPerMinute(rawSpeed raw: Double) -> Int {
        var best = HUDTheme.teleprompterMinimumWordsPerMinute
        var bestDistance = Double.greatestFiniteMagnitude
        for value in HUDTheme.teleprompterMinimumWordsPerMinute...HUDTheme.teleprompterMaximumWordsPerMinute {
            let scaled = Double(value) * paceCorrection(forWordsPerMinute: value)
            let distance = abs(scaled - raw)
            if distance < bestDistance {
                bestDistance = distance
                best = value
            }
        }
        return best
    }

    /// Темп в границах ползунка скорости.
    func clampedWordsPerMinute(textWidth: CGFloat) -> Int {
        min(max(wordsPerMinute(textWidth: textWidth),
                HUDTheme.teleprompterMinimumWordsPerMinute),
            HUDTheme.teleprompterMaximumWordsPerMinute)
    }

    /// Подпись темпа: ближайший ориентир и фактическая скорость.
    func paceDescription(textWidth: CGFloat) -> String {
        guard wordCount > 0 else { return "" }
        let wordsPerMinute = clampedWordsPerMinute(textWidth: textWidth)
        guard wordsPerMinute > 0 else { return "" }
        let nearest = TeleprompterPace.allCases.min {
            abs($0.wordsPerMinute - wordsPerMinute) < abs($1.wordsPerMinute - wordsPerMinute)
        }
        let value = "\(wordsPerMinute) слов/мин"
        guard let nearest,
              abs(nearest.wordsPerMinute - wordsPerMinute) <= HUDTheme.teleprompterPaceTolerance else {
            return value
        }
        return "\(nearest.title) · \(value)"
    }

    /// Переводит желаемый темп в скорость прокрутки с учётом длины текста.
    func setWordsPerMinute(_ value: Int, textWidth: CGFloat) {
        let target = min(max(value, HUDTheme.teleprompterMinimumWordsPerMinute),
                         HUDTheme.teleprompterMaximumWordsPerMinute)
        let words = max(wordCount, 1)
        let height = max(textHeight(textWidth: textWidth), fontSize * HUDTheme.teleprompterLineHeightFactor)
        let pointsPerSecond = Double(height) * Double(target) / (Double(words) * 60)
        // Поправка по замерам: на малых темпах прокрутка шла быстрее заявленной.
        let corrected = pointsPerSecond * Self.paceCorrection(forWordsPerMinute: target)
        speed = min(max(corrected, HUDTheme.teleprompterMinimumSpeed),
                    HUDTheme.teleprompterMaximumSpeed)
    }

    /// Коэффициент калибровки по замерам пользователя:
    /// слайдер 100 → фактически 124 сл/мин, 150 → 158, 250 → 250.
    static func paceCorrection(forWordsPerMinute value: Int) -> Double {
        let points: [(Int, Double)] = [(100, 0.81), (150, 0.95), (250, 1.0)]
        if value <= points[0].0 { return points[0].1 }
        if let last = points.last, value >= last.0 { return last.1 }
        for index in 0..<(points.count - 1) {
            let lower = points[index]
            let upper = points[index + 1]
            guard value <= upper.0 else { continue }
            let t = Double(value - lower.0) / Double(upper.0 - lower.0)
            return lower.1 + (upper.1 - lower.1) * t
        }
        return 1
    }

    var wordCount: Int {
        text.split(whereSeparator: { $0 == " " || $0 == "\n" || $0 == "\t" || $0 == "\r" }).count
    }

    private func textHeight(textWidth: CGFloat) -> CGFloat {
        let width = max(textWidth - 2 * HUDTheme.teleprompterInnerPadding, 40)
        return Self.textHeight(text, fontSize: fontSize, width: width)
    }

    private static func textHeight(_ text: String, fontSize: CGFloat, width: CGFloat) -> CGFloat {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: fontSize, weight: .semibold),
            .paragraphStyle: paragraph
        ]
        let rect = (text as NSString).boundingRect(with: CGSize(width: width,
                                                               height: .greatestFiniteMagnitude),
                                                   options: [.usesLineFragmentOrigin, .usesFontLeading],
                                                   attributes: attributes,
                                                   context: nil)
        return ceil(rect.height)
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

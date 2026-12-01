import SwiftUI
import UIKit
import Observation

/// Цвет кисти и фигур.
enum DrawColor: String, CaseIterable, Identifiable, Equatable {
    case white, black, red, blue, green, yellow

    var id: String { rawValue }

    var title: String {
        switch self {
        case .white: return "Белый"
        case .black: return "Чёрный"
        case .red: return "Красный"
        case .blue: return "Синий"
        case .green: return "Зелёный"
        case .yellow: return "Жёлтый"
        }
    }

    var color: Color {
        switch self {
        case .white: return .white
        case .black: return .black
        case .red: return .red
        case .blue: return .blue
        case .green: return .green
        case .yellow: return .yellow
        }
    }

    var uiColor: UIColor {
        switch self {
        case .white: return .white
        case .black: return .black
        case .red: return .red
        case .blue: return .blue
        case .green: return .green
        case .yellow: return .yellow
        }
    }
}

/// Инструмент рисования.
enum ToolMode: String, CaseIterable, Identifiable {
    case pen, rectangle, arrow, text, select

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pen: return "Кисть"
        case .rectangle: return "Прямоугольник"
        case .arrow: return "Стрелка"
        case .text: return "Текст"
        case .select: return "Выбор"
        }
    }

    var systemImage: String {
        switch self {
        case .pen: return "pencil"
        case .rectangle: return "rectangle"
        case .arrow: return "arrow.up.right"
        case .text: return "textformat"
        case .select: return "cursorarrow.motionlines"
        }
    }
}

/// Один элемент рисунка. Координаты и размеры — нормализованные (0...1),
/// толщина линии — доля ширины холста.
struct DrawingElement: Identifiable, Equatable {
    let id = UUID()
    var kind: Kind
    var color: DrawColor
    var lineWidth: CGFloat

    enum Kind: Equatable {
        case stroke(points: [CGPoint])
        case rectangle(rect: CGRect)
        case arrow(from: CGPoint, to: CGPoint)
        /// Текст: точка привязки — левый верхний угол, размер — доля ширины холста.
        case text(value: String, origin: CGPoint, fontSize: CGFloat)
        /// Указатель-рука: залитая фигура с обводкой в заданном прямоугольнике.
        case hand(rect: CGRect)
    }

    var boundingBox: CGRect {
        switch kind {
        case .stroke(let points):
            guard let first = points.first else { return .zero }
            var minX = first.x, maxX = first.x, minY = first.y, maxY = first.y
            for p in points {
                minX = min(minX, p.x); maxX = max(maxX, p.x)
                minY = min(minY, p.y); maxY = max(maxY, p.y)
            }
            return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
        case .rectangle(let rect):
            return rect
        case .arrow(let from, let to):
            return CGRect(x: min(from.x, to.x), y: min(from.y, to.y),
                          width: abs(to.x - from.x), height: abs(to.y - from.y))
        case .text(let value, let origin, let fontSize):
            return CGRect(origin: origin,
                          size: DrawingElement.textSize(value, fontSize: fontSize))
        case .hand(let rect):
            return rect
        }
    }

    /// Оценка габаритов текста: по ширине холста (символ ≈ 0.56 кегля).
    static func textSize(_ value: String, fontSize: CGFloat) -> CGSize {
        let lines = value.split(separator: "\n", omittingEmptySubsequences: false)
        let longest = lines.map(\.count).max() ?? value.count
        return CGSize(width: CGFloat(max(longest, 1)) * fontSize * 0.56,
                      height: CGFloat(max(lines.count, 1)) * fontSize * 1.32)
    }
}

/// Хранит элементы рисунка и настройки инструмента.
@Observable
final class DrawingEngine {
    /// Готовые элементы.
    var elements: [DrawingElement] = []
    /// Включён ли режим рисования.
    var isDrawingEnabled = false
    /// Выбранный инструмент.
    var toolMode: ToolMode = .pen
    /// Выбранный цвет.
    var selectedColor: DrawColor = .white
    /// Толщина кисти в пунктах (на холсте превью).
    var brushWidth: CGFloat = 6
    /// Размер шрифта инструмента «Текст» в пунктах.
    var textFontSize: CGFloat = 24

    /// Элемент, который создаётся прямо сейчас (черновик).
    private(set) var draftElement: DrawingElement?
    /// Идёт ли жест перетаскивания.
    private(set) var isDragging = false
    /// Выбранный элемент (для перемещения/изменения размера).
    private(set) var selectedElementID: UUID?

    var elementsIncludingDraft: [DrawingElement] {
        guard let draftElement else { return elements }
        return elements + [draftElement]
    }

    private enum DragMode { case none, move, resize }
    private var dragMode: DragMode = .none
    private var dragStartPoint: CGPoint = .zero
    private var dragStartElement: DrawingElement?

    var selectedElement: DrawingElement? {
        guard let id = selectedElementID else { return nil }
        return elements.first { $0.id == id }
    }

    func normalizedWidth(canvasSize: CGSize) -> CGFloat {
        canvasSize.width > 0 ? brushWidth / canvasSize.width : 0.005
    }

    // MARK: - Жест: начало

    func begin(at point: CGPoint, canvasSize: CGSize) {
        isDragging = true
        switch toolMode {
        case .pen:
            draftElement = make(.stroke(points: [point]), canvasSize: canvasSize)
        case .rectangle:
            draftElement = make(.rectangle(rect: CGRect(origin: point, size: .zero)), canvasSize: canvasSize)
        case .arrow:
            draftElement = make(.arrow(from: point, to: point), canvasSize: canvasSize)
        case .text:
            // Текст добавляется после ввода строки — жест только фиксирует точку.
            draftElement = nil
        case .select:
            beginSelectDrag(at: point, canvasSize: canvasSize)
        }
    }

    /// Добавляет текстовый элемент в точке касания.
    func addText(_ value: String, at point: CGPoint, canvasSize: CGSize) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, canvasSize.width > 0 else { return }
        let fontSize = textFontSize / canvasSize.width
        elements.append(DrawingElement(kind: .text(value: trimmed, origin: point, fontSize: fontSize),
                                       color: selectedColor,
                                       lineWidth: normalizedWidth(canvasSize: canvasSize)))
    }

    // MARK: - Жест: продолжение

    func update(at point: CGPoint) {
        switch toolMode {
        case .pen:
            guard var el = draftElement, case .stroke(let points) = el.kind else { return }
            el.kind = .stroke(points: points + [point])
            draftElement = el
        case .rectangle:
            guard var el = draftElement, case .rectangle(let r) = el.kind else { return }
            el.kind = .rectangle(rect: rect(from: r.origin, to: point))
            draftElement = el
        case .arrow:
            guard var el = draftElement, case .arrow(let from, _) = el.kind else { return }
            el.kind = .arrow(from: from, to: point)
            draftElement = el
        case .text:
            break
        case .select:
            updateSelectDrag(to: point)
        }
    }

    // MARK: - Жест: конец

    func end(canvasSize: CGSize) {
        isDragging = false
        switch toolMode {
        case .pen:
            if let el = draftElement, case .stroke(let points) = el.kind, points.count > 1 {
                elements.append(el)
            }
        case .rectangle, .arrow:
            if let el = draftElement, el.boundingBox.width > 0.005 || el.boundingBox.height > 0.005 {
                elements.append(el)
            }
        case .text, .select:
            dragMode = .none
            dragStartElement = nil
        }
        draftElement = nil
    }

    // MARK: - Выбор/перемещение/изменение размера

    private func beginSelectDrag(at point: CGPoint, canvasSize: CGSize) {
        if let selected = selectedElement, isNearResizeHandle(point, of: selected, canvasSize: canvasSize) {
            dragMode = .resize
            dragStartPoint = point
            dragStartElement = selected
        } else if let hit = hitTest(point, canvasSize: canvasSize) {
            selectedElementID = hit.id
            dragMode = .move
            dragStartPoint = point
            dragStartElement = hit
        } else {
            selectedElementID = nil
            dragMode = .none
        }
    }

    private func updateSelectDrag(to point: CGPoint) {
        guard let id = selectedElementID, let snapshot = dragStartElement else { return }
        var updated = snapshot
        switch dragMode {
        case .move:
            updated.kind = translated(snapshot.kind, by: CGPoint(x: point.x - dragStartPoint.x,
                                                                  y: point.y - dragStartPoint.y))
        case .resize:
            updated.kind = resized(snapshot.kind, from: snapshot.boundingBox, to: point)
        case .none:
            break
        }
        if let index = elements.firstIndex(where: { $0.id == id }) {
            elements[index] = updated
        }
    }

    // MARK: - Вспомогательные

    private func make(_ kind: DrawingElement.Kind, canvasSize: CGSize) -> DrawingElement {
        DrawingElement(kind: kind, color: selectedColor, lineWidth: normalizedWidth(canvasSize: canvasSize))
    }

    private func rect(from origin: CGPoint, to point: CGPoint) -> CGRect {
        CGRect(x: min(origin.x, point.x), y: min(origin.y, point.y),
               width: abs(point.x - origin.x), height: abs(point.y - origin.y))
    }

    private func translated(_ kind: DrawingElement.Kind, by delta: CGPoint) -> DrawingElement.Kind {
        switch kind {
        case .stroke(let points):
            return .stroke(points: points.map { CGPoint(x: $0.x + delta.x, y: $0.y + delta.y) })
        case .rectangle(let rect):
            return .rectangle(rect: rect.offsetBy(dx: delta.x, dy: delta.y))
        case .arrow(let from, let to):
            return .arrow(from: CGPoint(x: from.x + delta.x, y: from.y + delta.y),
                          to: CGPoint(x: to.x + delta.x, y: to.y + delta.y))
        case .text(let value, let origin, let fontSize):
            return .text(value: value,
                         origin: CGPoint(x: origin.x + delta.x, y: origin.y + delta.y),
                         fontSize: fontSize)
        case .hand(let rect):
            return .hand(rect: rect.offsetBy(dx: delta.x, dy: delta.y))
        }
    }

    private func resized(_ kind: DrawingElement.Kind, from bounds: CGRect, to point: CGPoint) -> DrawingElement.Kind {
        let scaleX = abs(bounds.width) > 0.0001 ? (point.x - bounds.minX) / bounds.width : 1
        let scaleY = abs(bounds.height) > 0.0001 ? (point.y - bounds.minY) / bounds.height : 1
        func map(_ value: CGPoint) -> CGPoint {
            CGPoint(x: bounds.minX + (value.x - bounds.minX) * scaleX,
                    y: bounds.minY + (value.y - bounds.minY) * scaleY)
        }

        switch kind {
        case .stroke(let points):
            return .stroke(points: points.map(map))
        case .rectangle(let rect):
            return .rectangle(rect: CGRect(origin: map(rect.origin),
                                            size: CGSize(width: rect.width * scaleX,
                                                         height: rect.height * scaleY)).standardized)
        case .arrow(let from, let to):
            return .arrow(from: map(from), to: map(to))
        case .text(let value, let origin, let fontSize):
            return .text(value: value,
                         origin: map(origin),
                         fontSize: fontSize * max(scaleX, 0.2))
        case .hand(let rect):
            return .hand(rect: CGRect(origin: map(rect.origin),
                                      size: CGSize(width: rect.width * scaleX,
                                                   height: rect.height * scaleY)).standardized)
        }
    }

    private func hitTest(_ point: CGPoint, canvasSize: CGSize) -> DrawingElement? {
        let tolerance = 24 / max(canvasSize.width, 1)
        for element in elements.reversed() {
            if element.boundingBox.insetBy(dx: -tolerance, dy: -tolerance).contains(point) {
                return element
            }
        }
        return nil
    }

    private func isNearResizeHandle(_ point: CGPoint, of element: DrawingElement, canvasSize: CGSize) -> Bool {
        let box = element.boundingBox
        let handle = CGPoint(x: box.maxX, y: box.maxY)
        let tolerance = 28 / max(canvasSize.width, 1)
        return abs(point.x - handle.x) <= tolerance && abs(point.y - handle.y) <= tolerance
    }

    // MARK: - Отмена и очистка

    func undo() {
        if !elements.isEmpty { elements.removeLast() }
        selectedElementID = nil
    }

    func clear() {
        elements.removeAll()
        draftElement = nil
        selectedElementID = nil
    }
}

import SwiftUI
import UIKit

/// Иконка телесуфлёра: две короткие и две длинные черты, в правой верхней
/// четверти — буква «Т».
struct TeleprompterIconShape: Shape {
    func path(in rect: CGRect) -> Path {
        let width = rect.width
        let height = rect.height
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + width * x, y: rect.minY + height * y)
        }

        var path = Path()
        path.move(to: point(0, 0.12))
        path.addLine(to: point(0.46, 0.12))
        path.move(to: point(0, 0.38))
        path.addLine(to: point(0.46, 0.38))

        path.move(to: point(0.62, 0.08))
        path.addLine(to: point(0.98, 0.08))
        path.move(to: point(0.80, 0.08))
        path.addLine(to: point(0.80, 0.38))

        path.move(to: point(0, 0.64))
        path.addLine(to: point(1, 0.64))
        path.move(to: point(0, 0.9))
        path.addLine(to: point(1, 0.9))
        return path
    }
}

/// Кнопка вызова телесуфлёра в верхнем левом углу.
struct TeleprompterButton: View {
    let isActive: Bool
    let isLandscape: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            TeleprompterIconShape()
                .stroke(isActive ? HUDTheme.yellow : HUDTheme.primaryIcon,
                        style: StrokeStyle(lineWidth: HUDTheme.lineWidth,
                                           lineCap: .round,
                                           lineJoin: .round))
                .frame(width: HUDTheme.teleprompterIconSize,
                       height: HUDTheme.teleprompterIconSize * 0.8)
                .rotationEffect(.degrees(isLandscape ? 90 : 0))
                .animation(.easeInOut(duration: HUDTheme.rotationDuration), value: isLandscape)
                .frame(width: HUDTheme.settingsButtonSize, height: HUDTheme.settingsButtonSize)
                .background(HUDTheme.glass, in: Circle())
                .overlay(Circle().stroke(HUDTheme.settingsBorder,
                                         lineWidth: HUDTheme.buttonBorderWidth))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Телесуфлёр")
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }
}

/// Блок ввода и редактирования текста.
struct TeleprompterEditorView: View {
    @Bindable var controller: TeleprompterController
    let hapticsEnabled: Bool
    /// Ширина блока демонстрации: по ней считается темп речи.
    let displayWidth: CGFloat
    let onConfirm: () -> Void
    let onClose: () -> Void

    @FocusState private var isTextEditorFocused: Bool

    var body: some View {
        VStack(spacing: HUDTheme.teleprompterEditorSpacing) {
            header
            textWindow
            HStack(spacing: 8) {
                pasteButton
                Spacer(minLength: 0)
                Text(verbatim: "\(Int(controller.fontSize.rounded())) pt")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.6))
                    .monospacedDigit()
            }
            slider(title: "Шрифт",
                   value: Binding(get: { Double(controller.fontSize) },
                                  set: { controller.fontSize = CGFloat($0) }),
                   range: Double(HUDTheme.teleprompterMinimumFontSize)...Double(HUDTheme.teleprompterMaximumFontSize))
            colorRow
            slider(title: "Прозрачность",
                   value: Binding(get: { controller.opacity },
                                  set: { controller.opacity = $0 }),
                   range: HUDTheme.teleprompterMinimumOpacity...HUDTheme.teleprompterMaximumOpacity)
            speedCaption
            speedSlider
        }
        .padding(12)
        .background {
            RoundedRectangle(cornerRadius: HUDTheme.teleprompterPanelCornerRadius)
                .fill(HUDTheme.ink.opacity(0.88))
                .overlay {
                    RoundedRectangle(cornerRadius: HUDTheme.teleprompterPanelCornerRadius)
                        .stroke(Color.white.opacity(0.13), lineWidth: 1)
                }
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Text("Телесуфлёр")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)
            Spacer(minLength: 0)
            Button {
                playHaptic()
                isTextEditorFocused = false
                onClose()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(HUDTheme.primaryIcon)
                    .frame(width: 26, height: 26)
                    .background(Color.white.opacity(0.12), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Закрыть телесуфлёр")

            Button {
                playHaptic()
                isTextEditorFocused = false
                onConfirm()
            } label: {
                Image(systemName: "checkmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Color.black)
                    .frame(width: 30, height: 30)
                    .background(HUDTheme.yellow, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Применить и перейти к показу")
        }
    }

    private var textWindow: some View {
        ZStack(alignment: .topLeading) {
            TextEditor(text: $controller.text)
                .focused($isTextEditorFocused)
                .font(.system(size: HUDTheme.teleprompterEditorFontSize, weight: .medium))
                .foregroundStyle(.white)
                .scrollContentBackground(.hidden)
                .padding(.horizontal, 4)
                .padding(.vertical, 2)
                .frame(height: HUDTheme.teleprompterEditorTextHeight)

            if controller.text.isEmpty {
                Text("Введите текст телесуфлёра")
                    .font(.system(size: HUDTheme.teleprompterEditorFontSize, weight: .medium))
                    .foregroundStyle(.white.opacity(0.35))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 10)
                    .allowsHitTesting(false)
            }
        }
        .background(HUDTheme.settingsTextFieldFill,
                    in: RoundedRectangle(cornerRadius: HUDTheme.settingsTextFieldCornerRadius))
    }

    private var pasteButton: some View {
        Button {
            playHaptic()
            if let pasted = UIPasteboard.general.string, !pasted.isEmpty {
                controller.text = pasted
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "doc.on.clipboard")
                    .font(.system(size: 11, weight: .semibold))
                Text("Вставить из буфера")
                    .font(.system(size: 11, weight: .semibold))
            }
            .foregroundStyle(HUDTheme.yellow)
            .padding(.horizontal, 9)
            .frame(height: 26)
            .background(Color.white.opacity(0.12),
                        in: RoundedRectangle(cornerRadius: HUDTheme.settingsOptionCornerRadius))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Вставить текст из буфера обмена")
    }

    private var colorRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(TeleprompterColor.allCases) { value in
                    colorSample(value)
                }
            }
        }
        .frame(height: HUDTheme.teleprompterColorSampleSize + 8)
    }

    private func colorSample(_ value: TeleprompterColor) -> some View {
        let isSelected = controller.color == value
        return Button {
            playHaptic()
            controller.color = value
        } label: {
            Text(verbatim: "A")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(value.color)
                .frame(width: HUDTheme.teleprompterColorSampleSize,
                       height: HUDTheme.teleprompterColorSampleSize)
                .background(Color.white.opacity(0.12), in: Circle())
                .overlay {
                    Circle()
                        .stroke(isSelected ? HUDTheme.yellow : Color.clear, lineWidth: 2)
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Цвет текста: \(value.title)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// Темп речи справа над ползунком скорости.
    private var speedCaption: some View {
        HStack(spacing: 0) {
            Spacer(minLength: 0)
            Text(controller.paceDescription(textWidth: displayWidth))
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.white.opacity(0.65))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(height: 12)
    }

    /// Ползунок скорости в словах в минуту; на ориентирах даёт тактильный тик.
    private var speedSlider: some View {
        HStack(spacing: 8) {
            Text("Скорость")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white.opacity(0.8))
                .frame(width: HUDTheme.teleprompterSliderTitleWidth, alignment: .leading)
            Slider(value: Binding(
                get: { Double(controller.clampedWordsPerMinute(textWidth: displayWidth)) },
                set: { updateSpeed(to: Int($0.rounded())) }
            ),
            in: Double(HUDTheme.teleprompterMinimumWordsPerMinute)...Double(HUDTheme.teleprompterMaximumWordsPerMinute),
            step: 1)
            .tint(HUDTheme.yellow)
        }
    }

    private func updateSpeed(to wordsPerMinute: Int) {
        let previous = controller.clampedWordsPerMinute(textWidth: displayWidth)
        controller.setWordsPerMinute(wordsPerMinute, textWidth: displayWidth)
        let crossedPace = TeleprompterPace.allCases.contains { pace in
            let value = pace.wordsPerMinute
            return (previous < value && wordsPerMinute >= value)
                || (previous > value && wordsPerMinute <= value)
        }
        if crossedPace {
            playHaptic()
        }
    }

    private func slider(title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white.opacity(0.8))
                .frame(width: HUDTheme.teleprompterSliderTitleWidth, alignment: .leading)
            Slider(value: value, in: range)
                .tint(HUDTheme.yellow)
        }
    }

    private func playHaptic() {
        guard hapticsEnabled else { return }
        Haptics.selection()
    }
}

/// Блок демонстрации: текст едет снизу вверх, блок перетаскивается пальцем.
struct TeleprompterDisplayView: View {
    let controller: TeleprompterController
    let size: CGSize

    var body: some View {
        ZStack(alignment: .top) {
            if controller.text.isEmpty {
                Text("Текст телесуфлёра")
                    .font(.system(size: controller.fontSize * 0.7, weight: .medium))
                    .foregroundStyle(.white.opacity(0.45))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Text(controller.text)
                    .font(.system(size: controller.fontSize, weight: .semibold))
                    .foregroundStyle(controller.color.color)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(width: max(0, size.width - 2 * HUDTheme.teleprompterInnerPadding))
                    .offset(y: size.height - controller.offset)
            }
        }
        .frame(width: size.width, height: size.height)
        .background(Color.black.opacity(HUDTheme.teleprompterBackgroundOpacity),
                    in: RoundedRectangle(cornerRadius: HUDTheme.teleprompterPanelCornerRadius))
        .clipShape(RoundedRectangle(cornerRadius: HUDTheme.teleprompterPanelCornerRadius))
        .opacity(controller.opacity)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Блок показа текста телесуфлёра")
    }
}

/// Пульт управления телесуфлёром.
struct TeleprompterRemoteView: View {
    let controller: TeleprompterController
    let size: CGSize
    let hapticsEnabled: Bool
    let onEdit: () -> Void
    let onPersist: () -> Void
    @Binding var center: CGPoint?
    let containerSize: CGSize
    let field: CGRect
    let defaultCenter: CGPoint

    @State private var knobTranslation: CGSize = .zero
    @State private var lastDragTranslation: CGSize = .zero
    @State private var lineAccumulator: CGFloat = 0
    @State private var panelDragBase: CGPoint?

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: HUDTheme.panelCornerRadius)
                .fill(HUDTheme.glass)
                .overlay {
                    RoundedRectangle(cornerRadius: HUDTheme.panelCornerRadius)
                        .stroke(Color.white.opacity(0.13), lineWidth: 1)
                }
                .contentShape(RoundedRectangle(cornerRadius: HUDTheme.panelCornerRadius))
                .gesture(panelDrag)

            axes
            arrowHints
            dotsButton
            resetButton
            decreaseFontButton
            increaseFontButton
            knob
        }
        .frame(width: size.width, height: size.height)
        .accessibilityElement(children: .contain)
    }

    private var panelCenter: CGPoint {
        CGPoint(x: size.width / 2, y: size.height / 2)
    }

    private var axes: some View {
        ZStack {
            Rectangle()
                .fill(Color.white.opacity(0.16))
                .frame(width: 1, height: size.height - HUDTheme.teleprompterRemoteAxisInset * 2)
                .position(panelCenter)
            Rectangle()
                .fill(Color.white.opacity(0.16))
                .frame(width: max(0, size.width - HUDTheme.teleprompterRemoteSideAxisInset * 2),
                       height: 1)
                .position(panelCenter)
        }
        .allowsHitTesting(false)
    }

    private var arrowHints: some View {
        ZStack {
            Image(systemName: "chevron.up")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(HUDTheme.primaryIcon)
                .position(x: panelCenter.x, y: HUDTheme.teleprompterRemoteAxisInset + 2)
            Image(systemName: "chevron.down")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(HUDTheme.primaryIcon)
                .position(x: panelCenter.x, y: size.height - HUDTheme.teleprompterRemoteAxisInset - 2)
            Image(systemName: "chevron.left.2")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(HUDTheme.primaryIcon)
                .position(x: HUDTheme.teleprompterRemoteSideArrowInset, y: panelCenter.y)
            Image(systemName: "chevron.right.2")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(HUDTheme.primaryIcon)
                .position(x: size.width - HUDTheme.teleprompterRemoteSideArrowInset,
                          y: panelCenter.y)
        }
        .allowsHitTesting(false)
    }

    private var dotsButton: some View {
        Button {
            playHaptic()
            onEdit()
        } label: {
            VStack(spacing: 3) {
                ForEach(0..<3, id: \.self) { _ in
                    HStack(spacing: 3) {
                        ForEach(0..<2, id: \.self) { _ in
                            Circle()
                                .fill(HUDTheme.primaryIcon)
                                .frame(width: 3.5, height: 3.5)
                        }
                    }
                }
            }
            .frame(width: HUDTheme.teleprompterDotsHitSize,
                   height: HUDTheme.teleprompterDotsHitSize)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .position(x: HUDTheme.teleprompterRemoteCornerInset + HUDTheme.teleprompterRemoteCornerHitSize / 2,
                  y: HUDTheme.teleprompterRemoteCornerInset + HUDTheme.teleprompterRemoteCornerHitSize / 2)
        .accessibilityLabel("Вернуться к вводу текста и скрыть пульт")
    }

    private var resetButton: some View {
        Button {
            playHaptic()
            controller.resetToStart()
        } label: {
            Image(systemName: "arrow.counterclockwise")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(HUDTheme.primaryIcon)
                .frame(width: HUDTheme.teleprompterRemoteCornerHitSize,
                       height: HUDTheme.teleprompterRemoteCornerHitSize)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .position(x: size.width - HUDTheme.teleprompterRemoteCornerInset - HUDTheme.teleprompterRemoteCornerHitSize / 2,
                  y: HUDTheme.teleprompterRemoteCornerInset + HUDTheme.teleprompterRemoteCornerHitSize / 2)
        .accessibilityLabel("Вернуть текст в начало")
    }

    /// Уменьшение текста: крупная «А» и меньшая «А».
    private var decreaseFontButton: some View {
        Button {
            changeFontSize(by: -HUDTheme.teleprompterFontStep)
        } label: {
            HStack(spacing: 1) {
                Text(verbatim: "А").font(.system(size: 13, weight: .bold))
                Text(verbatim: "А").font(.system(size: 9, weight: .bold))
            }
            .foregroundStyle(HUDTheme.primaryIcon)
            .frame(width: HUDTheme.teleprompterRemoteCornerHitSize,
                   height: HUDTheme.teleprompterRemoteCornerHitSize)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .position(x: HUDTheme.teleprompterRemoteCornerInset + HUDTheme.teleprompterRemoteCornerHitSize / 2,
                  y: size.height - HUDTheme.teleprompterRemoteCornerInset - HUDTheme.teleprompterRemoteCornerHitSize / 2)
        .accessibilityLabel("Уменьшить текст")
    }

    /// Увеличение текста: меньшая «А» и крупная «А».
    private var increaseFontButton: some View {
        Button {
            changeFontSize(by: HUDTheme.teleprompterFontStep)
        } label: {
            HStack(spacing: 1) {
                Text(verbatim: "А").font(.system(size: 9, weight: .bold))
                Text(verbatim: "А").font(.system(size: 13, weight: .bold))
            }
            .foregroundStyle(HUDTheme.primaryIcon)
            .frame(width: HUDTheme.teleprompterRemoteCornerHitSize,
                   height: HUDTheme.teleprompterRemoteCornerHitSize)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .position(x: size.width - HUDTheme.teleprompterRemoteCornerInset - HUDTheme.teleprompterRemoteCornerHitSize / 2,
                  y: size.height - HUDTheme.teleprompterRemoteCornerInset - HUDTheme.teleprompterRemoteCornerHitSize / 2)
        .accessibilityLabel("Увеличить текст")
    }

    private func changeFontSize(by delta: CGFloat) {
        playHaptic()
        controller.fontSize = min(max(controller.fontSize + delta,
                                      HUDTheme.teleprompterMinimumFontSize),
                                  HUDTheme.teleprompterMaximumFontSize)
        onPersist()
    }

    private var panelDrag: some Gesture {
        DragGesture(minimumDistance: 4, coordinateSpace: .global)
            .onChanged { value in
                guard containerSize.width > 0, containerSize.height > 0 else { return }
                let base: CGPoint
                if let panelDragBase {
                    base = panelDragBase
                } else {
                    let start = center.map {
                        CGPoint(x: $0.x * containerSize.width, y: $0.y * containerSize.height)
                    } ?? defaultCenter
                    panelDragBase = start
                    base = start
                }
                let halfWidth = size.width / 2
                let halfHeight = size.height / 2
                let x = min(max(base.x + value.translation.width, field.minX + halfWidth),
                            field.maxX - halfWidth)
                let y = min(max(base.y + value.translation.height, field.minY + halfHeight),
                            field.maxY - halfHeight)
                center = CGPoint(x: x / containerSize.width, y: y / containerSize.height)
            }
            .onEnded { _ in panelDragBase = nil }
    }

    private var knob: some View {        Circle()
            .fill(HUDTheme.yellow)
            .frame(width: HUDTheme.teleprompterKnobSize, height: HUDTheme.teleprompterKnobSize)
            .overlay {
                Image(systemName: controller.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: HUDTheme.teleprompterKnobIconSize, weight: .bold))
                    .foregroundStyle(Color.black)
                    .offset(x: controller.isPlaying ? 0 : 1.5)
            }
            .overlay {
                Circle().stroke(Color.black.opacity(0.25), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.45), radius: 8, x: 0, y: 4)
            .offset(knobTranslation)
            .position(panelCenter)
            .gesture(knobDrag)
            .accessibilityLabel(controller.isPlaying ? "Пауза телесуфлёра" : "Запустить телесуфлёр")
    }

    private var knobDrag: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .global)
            .onChanged { value in
                let deltaX = value.translation.width - lastDragTranslation.width
                let deltaY = value.translation.height - lastDragTranslation.height
                lastDragTranslation = value.translation
                knobTranslation = CGSize(
                    width: min(max(value.translation.width,
                                   -HUDTheme.teleprompterKnobTravel),
                               HUDTheme.teleprompterKnobTravel),
                    height: min(max(value.translation.height,
                                    -HUDTheme.teleprompterKnobTravel),
                                HUDTheme.teleprompterKnobTravel)
                )
                guard abs(deltaX) > 0.01 || abs(deltaY) > 0.01 else { return }
                if abs(deltaX) > 0.01 {
                    controller.adjustSpeed(points: deltaX)
                }
                lineAccumulator += deltaY
                while lineAccumulator <= -HUDTheme.teleprompterLineScrollStep {
                    controller.scroll(lines: 1)
                    lineAccumulator += HUDTheme.teleprompterLineScrollStep
                    playHaptic()
                }
                while lineAccumulator >= HUDTheme.teleprompterLineScrollStep {
                    controller.scroll(lines: -1)
                    lineAccumulator -= HUDTheme.teleprompterLineScrollStep
                    playHaptic()
                }
            }
            .onEnded { value in
                lastDragTranslation = .zero
                lineAccumulator = 0
                let movement = hypot(value.translation.width, value.translation.height)
                if movement < HUDTheme.teleprompterTapMovementThreshold {
                    playHaptic()
                    controller.togglePlayback()
                }
                withAnimation(.easeOut(duration: HUDTheme.stateTransitionDuration)) {
                    knobTranslation = .zero
                }
                onPersist()
            }
    }

    private func playHaptic() {
        guard hapticsEnabled else { return }
        Haptics.selection()
    }
}

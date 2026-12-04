import SwiftUI
import UIKit

struct CaptureBarView: View {
    let isLandscape: Bool
    let hasTorch: Bool
    let isTorchOn: Bool
    let isFrontLightOn: Bool
    let isFrontLightAvailable: Bool
    let isRecording: Bool
    let isCapturing: Bool
    let isProcessingAudio: Bool
    let isApplyingSettings: Bool
    let hapticsEnabled: Bool
    let recordingDuration: String
    let onToggleTorch: () -> Void
    let onToggleFrontLight: () -> Void
    let onStopRecording: () -> Void
    let onCapturePhoto: () -> Void
    let onStartRecording: () -> Void
    let onSwapCameras: () -> Void

    var body: some View {
        HStack(spacing: HUDTheme.captureBarItemSpacing) {
            Button {
                playHaptic()
                onToggleFrontLight()
            } label: {
                HUDIconGlyph(systemName: isFrontLightOn ? "sun.max.fill" : "sun.max",
                             size: HUDTheme.captureButtonSize, isLandscape: isLandscape)
            }
            .buttonStyle(HUDIconButtonStyle(isActive: isFrontLightOn,
                                            isCapture: true,
                                            size: HUDTheme.captureButtonSize,
                                            cornerRadius: HUDTheme.captureButtonCornerRadius))
            .disabled(!isFrontLightAvailable || isApplyingSettings || isProcessingAudio)
            .accessibilityLabel(isFrontLightOn
                                ? "Выключить фронтальную подсветку"
                                : "Включить фронтальную подсветку")

            Button {
                playHaptic()
                onToggleTorch()
            } label: {
                HUDIconGlyph(systemName: isTorchOn ? "flashlight.on.fill" : "flashlight.off.fill",
                             size: HUDTheme.captureButtonSize, isLandscape: isLandscape)
            }
            .buttonStyle(HUDIconButtonStyle(isActive: isTorchOn, isCapture: true,
                                            size: HUDTheme.captureButtonSize,
                                            cornerRadius: HUDTheme.captureButtonCornerRadius))
            .disabled(!hasTorch || isApplyingSettings || isProcessingAudio)
            .accessibilityLabel(isTorchOn ? "Выключить фонарик" : "Включить фонарик")

            Spacer(minLength: 0)

            if isProcessingAudio || isCapturing {
                ProgressView()
                    .tint(.white)
                    .frame(width: HUDTheme.recordButtonSize, height: HUDTheme.recordButtonSize)
                    .accessibilityLabel(isProcessingAudio ? "Обработка звука" : "Сохранение снимка")
            } else {
                Button {
                    playHaptic()
                    isRecording ? onStopRecording() : onStartRecording()
                } label: {
                    ZStack {
                        Circle()
                            .fill(HUDTheme.glass)
                            .frame(width: HUDTheme.recordButtonSize, height: HUDTheme.recordButtonSize)
                        Circle()
                            .stroke(HUDTheme.recordBorder, lineWidth: HUDTheme.lineWidth)
                            .frame(width: HUDTheme.recordButtonSize, height: HUDTheme.recordButtonSize)
                        RoundedRectangle(cornerRadius: isRecording
                                         ? HUDTheme.recordStopCornerRadius
                                         : HUDTheme.recordInnerSize / 2)
                            .fill(HUDTheme.captureRed)
                            .frame(width: isRecording ? HUDTheme.recordStopSize : HUDTheme.recordInnerSize,
                                   height: isRecording ? HUDTheme.recordStopSize : HUDTheme.recordInnerSize)
                            .animation(.easeInOut(duration: HUDTheme.stateTransitionDuration), value: isRecording)
                    }
                    .frame(width: HUDTheme.recordButtonSize, height: HUDTheme.recordButtonSize)
                    .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .disabled(isApplyingSettings || isProcessingAudio)
                .accessibilityLabel(isRecording ? "Остановить запись" : "Начать запись")
            }

            Spacer(minLength: 0)

            Button {
                playHaptic()
                onSwapCameras()
            } label: {
                HUDIconGlyph(systemName: "arrow.triangle.2.circlepath",
                             size: HUDTheme.captureButtonSize, isLandscape: isLandscape)
            }
            .buttonStyle(HUDIconButtonStyle(isCapture: true, size: HUDTheme.captureButtonSize,
                                            cornerRadius: HUDTheme.captureButtonCornerRadius))
            .disabled(isApplyingSettings || isProcessingAudio)
            .accessibilityLabel("Поменять камеры местами")

            Button {
                playHaptic()
                onCapturePhoto()
            } label: {
                HUDIconGlyph(systemName: "camera", size: HUDTheme.captureButtonSize,
                             isLandscape: isLandscape)
            }
            .buttonStyle(HUDIconButtonStyle(isCapture: true, size: HUDTheme.captureButtonSize,
                                            cornerRadius: HUDTheme.captureButtonCornerRadius))
            .disabled(isRecording || isCapturing || isApplyingSettings || isProcessingAudio)
            .accessibilityLabel("Сделать фото")
        }
        .overlay(alignment: .top) {
            if isRecording {
                Text(recordingDuration)
                    .font(.system(size: HUDTheme.recordingLabelFontSize, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white)
                    .offset(y: -HUDTheme.recordingLabelOffset)
                    .accessibilityLabel("Длительность записи \(recordingDuration)")
            }
        }
        .padding(.horizontal, HUDTheme.captureBarInset)
        .padding(.top, HUDTheme.captureBarTopPadding)
    }

    private func playHaptic() {
        guard hapticsEnabled else { return }
        Haptics.impact()
    }
}

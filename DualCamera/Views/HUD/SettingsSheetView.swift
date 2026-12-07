import SwiftUI

struct SettingsSheetView: View {
    @Bindable var settings: CameraSettings
    let isRecording: Bool
    let hasImportedMedia: Bool
    let imageAdjustmentError: String?

    @Environment(\.dismiss) private var dismiss

    /// Версия сборки — чтобы на устройстве было видно, что установлено.
    private static var versionText: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "—"
        let build = info?["CFBundleVersion"] as? String ?? "—"
        return "версия \(short) (\(build))"
    }

    var body: some View {
        VStack(spacing: 0) {
            grabber
            heading
            GeometryReader { proxy in
                ScrollView {
                    settingsControls
                        // Ширина задаётся вручную: иначе широкий ряд кнопок
                        // растягивает содержимое и тумблеры уезжают за край.
                        .frame(width: proxy.size.width)
                        .disabled(isRecording)
                        .toggleStyle(.switch)
                        .tint(HUDTheme.yellow)
                }
                .scrollIndicators(.hidden)
            }
        }
        .padding(.horizontal, HUDTheme.settingsHorizontalPadding)
        .background(HUDTheme.settingsBackground)
        .clipped()
        .preferredColorScheme(.dark)
    }

    private var grabber: some View {
        Capsule()
            .fill(HUDTheme.settingsGrabber)
            .frame(width: HUDTheme.settingsGrabberWidth,
                   height: HUDTheme.settingsGrabberHeight)
            .padding(.top, HUDTheme.settingsTopPadding)
            .padding(.bottom, HUDTheme.settingsHeadingSpacing)
    }

    private var heading: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Настройки")
                    .font(.system(size: HUDTheme.settingsTitleFontSize, weight: .semibold))
                    .foregroundStyle(.white)
                Text(Self.versionText)
                    .font(.system(size: HUDTheme.settingsHintFontSize))
                    .foregroundStyle(HUDTheme.settingsSecondaryText)
            }
            Spacer()
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: HUDTheme.settingsCloseIconSize, weight: .medium))
                    .foregroundStyle(HUDTheme.settingsSecondaryText)
                    .frame(width: HUDTheme.settingsCloseButtonSize,
                           height: HUDTheme.settingsCloseButtonSize)
                    .background(HUDTheme.settingsCloseFill, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Закрыть настройки")
        }
        .padding(.bottom, HUDTheme.settingsGroupSpacing)
    }

    private var settingsControls: some View {
        VStack(alignment: .leading, spacing: HUDTheme.settingsGroupSpacing) {
            aspectRatioGroup
            resolutionGroup
            frameRateGroup
            audioQualityGroup
            noiseSuppressionGroup
            settingsToggle("Стабилизация", isOn: $settings.stabilizationEnabled)
            settingsToggle("Дата и время на экране", isOn: $settings.dateTimeEnabled)
            settingsToggle("Показать сетку", isOn: $settings.gridEnabled)
            settingsToggle("Тактильная отдача", isOn: $settings.hapticsEnabled)
            if let imageAdjustmentError {
                Text(imageAdjustmentError)
                    .font(.system(size: HUDTheme.settingsHintFontSize))
                    .foregroundStyle(HUDTheme.yellow)
            }
        }
        .padding(.bottom, HUDTheme.settingsBottomPadding)
        .sensoryFeedback(.impact(weight: .light), trigger: settings.aspectRatio) { _, _ in settings.hapticsEnabled }
        .sensoryFeedback(.impact(weight: .light), trigger: settings.resolution) { _, _ in settings.hapticsEnabled }
        .sensoryFeedback(.impact(weight: .light), trigger: settings.frameRate) { _, _ in settings.hapticsEnabled }
        .sensoryFeedback(.impact(weight: .light), trigger: settings.audioQuality) { _, _ in settings.hapticsEnabled }
        .sensoryFeedback(.impact(weight: .light), trigger: settings.noiseSuppression) { _, _ in settings.hapticsEnabled }
        .sensoryFeedback(.impact(weight: .light), trigger: settings.stabilizationEnabled) { _, _ in settings.hapticsEnabled }
        .sensoryFeedback(.impact(weight: .light), trigger: settings.dateTimeEnabled) { _, _ in settings.hapticsEnabled }
        .sensoryFeedback(.impact(weight: .light), trigger: settings.gridEnabled) { _, _ in settings.hapticsEnabled }
        .sensoryFeedback(.impact(weight: .light), trigger: settings.hapticsEnabled) { _, _ in settings.hapticsEnabled }
    }

    /// Строка-переключатель: тумблер не прижимается к правому краю листа.
    private func settingsToggle(_ title: String, isOn: Binding<Bool>) -> some View {
        Toggle(title, isOn: isOn)
            .padding(.trailing, HUDTheme.settingsToggleTrailingInset)
    }

    private var aspectRatioGroup: some View {
        optionGroup("Формат кадра") {
            HStack(spacing: HUDTheme.settingsOptionSpacing) {
                ForEach(CaptureAspectRatio.allCases, id: \.id) { value in
                    optionButton(value.rawValue, isSelected: settings.aspectRatio == value) {
                        settings.aspectRatio = value
                    }
                }
            }
        }
    }

    private var resolutionGroup: some View {
        optionGroup("Режим видео") {
            HStack(spacing: HUDTheme.settingsOptionSpacing) {
                ForEach(VideoResolution.allCases, id: \.id) { value in
                    optionButton(value.rawValue, isSelected: settings.resolution == value) {
                        settings.resolution = value
                    }
                }
            }
        }
    }

    private var frameRateGroup: some View {
        optionGroup("Частота кадров") {
            HStack(spacing: HUDTheme.settingsOptionSpacing) {
                ForEach([VideoFrameRate.fps30, .fps24, .fps60], id: \.id) { value in
                    optionButton(value.title, isSelected: settings.frameRate == value) {
                        settings.frameRate = value
                    }
                }
            }
        }
    }

    private var audioQualityGroup: some View {
        optionGroup("Качество звука") {
            VStack(alignment: .leading, spacing: HUDTheme.settingsHintSpacing) {
                HStack(spacing: HUDTheme.settingsOptionSpacing) {
                    ForEach(AudioRecordingQuality.allCases, id: \.id) { value in
                        optionButton(value.title,
                                     isSelected: settings.audioQuality == value,
                                     isEnabled: !(hasImportedMedia && value == .appleLossless)) {
                            settings.audioQuality = value
                        }
                    }
                }
                if hasImportedMedia {
                    Text("Apple Lossless недоступен при записи с импортированным видео.")
                        .font(.system(size: HUDTheme.settingsHintFontSize))
                        .foregroundStyle(HUDTheme.settingsSecondaryText)
                }
            }
        }
    }

    private var noiseSuppressionGroup: some View {
        optionGroup("Шумоподавление") {
            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: HUDTheme.settingsOptionSpacing),
                GridItem(.flexible(), spacing: HUDTheme.settingsOptionSpacing)
            ], spacing: HUDTheme.settingsOptionSpacing) {
                ForEach(AudioNoiseSuppression.allCases) { value in
                    optionButton(value.title, isSelected: settings.noiseSuppression == value) {
                        settings.noiseSuppression = value
                    }
                }
            }
        }
    }

    private func optionGroup<Content: View>(
        _ title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: HUDTheme.settingsLabelSpacing) {
            Text(title)
                .font(.system(size: HUDTheme.settingsLabelFontSize, weight: .medium))
                .foregroundStyle(HUDTheme.settingsSecondaryText)
                .padding(.leading, HUDTheme.settingsLabelLeadingPadding)
            content()
                .padding(HUDTheme.settingsOptionsPadding)
                .background(HUDTheme.settingsOptionsFill,
                            in: RoundedRectangle(cornerRadius: HUDTheme.settingsOptionsCornerRadius))
        }
    }

    private func optionButton(_ title: String,
                              isSelected: Bool,
                              isEnabled: Bool = true,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: HUDTheme.settingsOptionFontSize, weight: .medium))
                .foregroundStyle(isSelected ? HUDTheme.yellow : HUDTheme.settingsOptionText)
                .lineLimit(1)
                .minimumScaleFactor(HUDTheme.settingsOptionMinimumScale)
                .padding(.horizontal, HUDTheme.settingsOptionHorizontalPadding)
                .frame(maxWidth: .infinity, minHeight: HUDTheme.settingsOptionHeight)
                .background {
                    RoundedRectangle(cornerRadius: HUDTheme.settingsOptionCornerRadius)
                        .fill(isSelected ? HUDTheme.settingsSelectedFill : .clear)
                        .overlay {
                            RoundedRectangle(cornerRadius: HUDTheme.settingsOptionCornerRadius)
                                .stroke(isSelected ? HUDTheme.settingsSelectedBorder : .clear,
                                        lineWidth: HUDTheme.buttonBorderWidth)
                        }
                }
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

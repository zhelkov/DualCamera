import SwiftUI

enum HUDTheme {
    static let yellow = Color(red: 1, green: 0.8471, blue: 0.302)
    static let ink = Color(red: 0.0314, green: 0.0353, blue: 0.0471)
    static let glass = Color(red: 0.0588, green: 0.0627, blue: 0.0784).opacity(0.3)
    static let line = Color.white.opacity(0.2)
    static let captureBorder = Color.white.opacity(0.22)
    static let captureActiveBorder = yellow.opacity(0.6)
    static let activeBorder = yellow.opacity(0.32)
    static let activeFill = yellow.opacity(0.3)
    static let captureRed = Color(red: 0.949, green: 0.2706, blue: 0.3137)
    static let settingsBorder = Color.white.opacity(0.16)
    static let recordBorder = Color.white.opacity(0.9)
    static let primaryIcon = Color.white.opacity(0.9)
    static let islandFill = Color.black.opacity(0.9)
    static let islandBorder = Color.white.opacity(0.04)
    static let splitDividerLine = Color.white.opacity(0.92)
    static let splitHandleFill = Color.white.opacity(0.96)
    static let splitHandleBorder = Color.white.opacity(0.7)
    static let splitHandleShadow = Color.black.opacity(0.4)
    static let pipPreviewInset: CGFloat = 16
    /// Отступ припаркованного окна PiP от границ кадра.
    static let pipParkInset: CGFloat = 3
    /// Границы размера окна PiP (доля меньшей стороны поля кадра).
    static let pipMinimumWidthFraction: CGFloat = 0.14
    static let pipMaximumWidthFraction: CGFloat = 0.6

    static let topStripMinimumHeight: CGFloat = 54
    static let bottomStripMinimumHeight: CGFloat = 110
    static let landscapeBottomStripMinimumHeight: CGFloat = 105
    static let landscapeSideStripMinimumWidth: CGFloat = 56
    static let landscapeSideStripSafeAreaAddition: CGFloat = 14
    static let topSafeAreaAddition: CGFloat = 36
    static let iconButtonSize: CGFloat = 38
    static let variantButtonSize: CGFloat = 34
    static let captureButtonSize: CGFloat = 46
    static let recordButtonSize: CGFloat = 76
    static let recordInnerSize: CGFloat = 58
    static let recordStopSize: CGFloat = 27
    static let settingsButtonSize: CGFloat = 42
    static let settingsIconSize: CGFloat = 22
    static let landscapeIconButtonSize: CGFloat = 32
    static let landscapeVariantButtonSize: CGFloat = 30
    static let islandWidth: CGFloat = 104
    static let islandHeight: CGFloat = 27
    static let controlColumnInset: CGFloat = 10
    static let captureBarInset: CGFloat = 31
    static let panelPadding: CGFloat = 4
    static let panelCornerRadius: CGFloat = 15
    static let variantCornerRadius: CGFloat = 11
    static let captureButtonCornerRadius: CGFloat = 23
    static let buttonBorderWidth: CGFloat = 1
    static let captureBarItemSpacing: CGFloat = 8
    static let recordStopCornerRadius: CGFloat = 7
    static let iconButtonCornerRadius: CGFloat = 12
    static let modeColumnGap: CGFloat = 8
    static let landscapeModeColumnGap: CGFloat = 4
    static let landscapeButtonGap: CGFloat = 3
    static let controlBlockGap: CGFloat = 4
    static let columnSpacing: CGFloat = 8
    static let islandTopInset: CGFloat = 10
    static let settingsRightInset: CGFloat = 14
    static let settingsTopMinimum: CGFloat = 56
    static let settingsTopInset: CGFloat = 10
    static let recordingLabelFontSize: CGFloat = 12
    static let recordingLabelOffset: CGFloat = 24
    static let statusLabelsYOffset: CGFloat = 12
    static let statusLabelsSpacing: CGFloat = 9
    static let drawingPaletteTopSpacing: CGFloat = 34
    static let filterLabelBottomOffset: CGFloat = 64
    static let filterLabelVisibleDuration: TimeInterval = 1.6
    static let cameraDateTimeEdgeInset: CGFloat = 10
    static let captureBarTopPadding: CGFloat = 16
    static let splitVariantMinimumHeight: CGFloat = 44
    static let splitHandleWidth: CGFloat = 25
    static let splitHandleHeight: CGFloat = 6
    static let splitHandleHitSize: CGFloat = 44
    static let splitHandleCornerRadius: CGFloat = 4
    static let splitHandleShadowRadius: CGFloat = 5
    static let splitDividerThickness: CGFloat = 1
    static let splitRatioAccessibilityStep: CGFloat = 0.02
    static let zoomPresetSpacing: CGFloat = 2
    static let zoomPresetMinimumWidth: CGFloat = 30
    static let zoomPresetHitSize: CGFloat = 42
    static let zoomPresetFontSize: CGFloat = 13
    static let drawingPalettePadding: CGFloat = 10
    static let drawingPaletteCornerRadius: CGFloat = 18
    static let drawingPaletteHorizontalInset: CGFloat = 12
    static let drawingPaletteRowSpacing: CGFloat = 6
    static let drawingToolSpacing: CGFloat = 8
    static let drawingToolButtonSize: CGFloat = 34
    static let drawingColorSpacing: CGFloat = 8
    static let drawingColorSize: CGFloat = 18
    static let drawingSelectedColorBorderWidth: CGFloat = 2
    static let drawingAdjustmentSpacing: CGFloat = 10
    static let drawingMinimumBrushWidth: CGFloat = 2
    static let drawingMaximumBrushWidth: CGFloat = 20
    static let drawingMinimumTextSize: CGFloat = 12
    static let drawingMaximumTextSize: CGFloat = 64
    static let drawingBrushSliderWidth: CGFloat = 112
    static let drawingBrushThumbSize: CGFloat = 14
    static let drawingBrushValueFontSize: CGFloat = 11
    static let drawingBrushValueWidth: CGFloat = 16
    static let drawingActionButtonSize: CGFloat = 32
    static let drawingActionGlyphSize: CGFloat = 18
    static let drawingSelectedColorBorder = Color.white
    static let drawingBrushValueColor = Color.white.opacity(0.8)
    static let filterMenuWidth: CGFloat = 48
    static let filterMenuHeight: CGFloat = 150
    static let filterMenuCornerRadius: CGFloat = 17
    static let filterOptionSize: CGFloat = 38
    static let filterOptionCornerRadius: CGFloat = 10
    static let filterOptionSpacing: CGFloat = 4
    static let filterCarouselVerticalInset: CGFloat = 56
    static let filterInactiveScale: CGFloat = 0.86
    static let filterInactiveOpacity: CGFloat = 0.72
    static let filterFlowerSize: CGFloat = 32
    static let filterPetalWidth: CGFloat = 8
    static let filterPetalHeight: CGFloat = 16
    static let filterPetalOffset: CGFloat = 8
    static let filterPetalRotation: Double = 45
    static let filterFlowerCenterSize: CGFloat = 10
    static let filterHintHeight: CGFloat = 16
    static let filterLabelFontSize: CGFloat = 11
    static let filterLabelHorizontalPadding: CGFloat = 9
    static let filterLabelVerticalPadding: CGFloat = 5
    static let filterLabelMaximumWidth: CGFloat = 180
    static let filterLabelYOffset: CGFloat = 12
    static let settingsGrabber = Color.white.opacity(0.3)
    static let settingsSecondaryText = Color(red: 0.655, green: 0.663, blue: 0.69)
    static let settingsCloseFill = Color.white.opacity(0.1)
    static let settingsOptionText = Color(red: 0.788, green: 0.796, blue: 0.82)
    static let settingsSelectedFill = yellow.opacity(0.14)
    static let settingsSelectedBorder = yellow.opacity(0.25)
    static let settingsBackground = Color(red: 0.086, green: 0.09, blue: 0.11)
    static let settingsOptionsFill = Color.white.opacity(0.045)
    static let settingsTextFieldFill = Color.white.opacity(0.06)
    static let settingsTopPadding: CGFloat = 10
    static let settingsGrabberWidth: CGFloat = 36
    static let settingsGrabberHeight: CGFloat = 4
    static let settingsHeadingSpacing: CGFloat = 17
    static let settingsTitleFontSize: CGFloat = 21
    static let settingsCloseIconSize: CGFloat = 14
    static let settingsCloseButtonSize: CGFloat = 32
    static let settingsGroupSpacing: CGFloat = 17
    static let settingsHintSpacing: CGFloat = 6
    static let settingsBottomPadding: CGFloat = 26
    static let settingsOptionSpacing: CGFloat = 7
    static let settingsHintFontSize: CGFloat = 11
    static let settingsHorizontalPadding: CGFloat = 20
    static let settingsLabelSpacing: CGFloat = 8
    static let settingsLabelLeadingPadding: CGFloat = 2
    static let settingsLabelFontSize: CGFloat = 12
    static let settingsOptionsPadding: CGFloat = 4
    static let settingsOptionsCornerRadius: CGFloat = 14
    static let settingsOptionFontSize: CGFloat = 12
    static let settingsOptionHeight: CGFloat = 37
    static let settingsOptionHorizontalPadding: CGFloat = 7
    /// Допустимое сжатие подписи, чтобы ряд кнопок не выходил за блок.
    static let settingsOptionMinimumScale: CGFloat = 0.7
    /// Отступ тумблера от правого края листа настроек.
    static let settingsToggleTrailingInset: CGFloat = 12
    /// Всплывающие панели (размер PiP, настройки фото) гаснут после простоя.
    static let panelAutoHideDelay: TimeInterval = 2
    static let settingsOptionCornerRadius: CGFloat = 10
    static let settingsTextFieldPadding: CGFloat = 10
    static let settingsTextFieldCornerRadius: CGFloat = 10
    static let teleprompterMinimumLines: Int = 2
    static let teleprompterMaximumLines: Int = 5
    static let settingsSheetHeight: CGFloat = 0.79
    static let settingsSheetCornerRadius: CGFloat = 28
    static let cameraDateTimeFontSize: CGFloat = 11
    static let cameraOverlayHorizontalPadding: CGFloat = 9
    static let cameraOverlayVerticalPadding: CGFloat = 5
    static let cameraDateTimeBottomInset: CGFloat = 168

    // MARK: Телесуфлёр
    static let teleprompterIconSize: CGFloat = 21
    static let teleprompterSideInset: CGFloat = 14
    /// Высота блока демонстрации — доля высоты поля кадра.
    static let teleprompterHeightFraction: CGFloat = 0.25
    static let teleprompterPanelCornerRadius: CGFloat = 14
    static let teleprompterInnerPadding: CGFloat = 12
    static let teleprompterBackgroundOpacity: Double = 0.55
    static let teleprompterLineHeightFactor: CGFloat = 1.35
    static let teleprompterDefaultFontSize: CGFloat = 22
    static let teleprompterMinimumFontSize: CGFloat = 14
    static let teleprompterMaximumFontSize: CGFloat = 56
    static let teleprompterFontStep: CGFloat = 2
    /// Допуск, при котором показывается ориентир темпа речи.
    static let teleprompterPaceTolerance: Int = 18
    static let teleprompterDefaultOpacity: Double = 0.9
    static let teleprompterMinimumOpacity: Double = 0.15
    static let teleprompterMaximumOpacity: Double = 1
    static let teleprompterDefaultSpeed: Double = 40
    static let teleprompterMinimumSpeed: Double = 6
    static let teleprompterMaximumSpeed: Double = 220
    /// Границы ползунка скорости в словах в минуту.
    static let teleprompterMinimumWordsPerMinute: Int = 60
    static let teleprompterMaximumWordsPerMinute: Int = 250
    /// Прирост скорости (точек в секунду) на одну точку горизонтального хода кнопки.
    static let teleprompterSpeedPerPoint: Double = 0.8
    /// Ход пальца, после которого текст сдвигается ровно на одну строку.
    static let teleprompterLineScrollStep: CGFloat = 22
    static let teleprompterTapMovementThreshold: CGFloat = 6
    static let teleprompterEditorTextHeight: CGFloat = 104
    static let teleprompterEditorFontSize: CGFloat = 15
    static let teleprompterEditorSpacing: CGFloat = 8
    static let teleprompterSliderTitleWidth: CGFloat = 84
    static let teleprompterColorSampleSize: CGFloat = 28
    static let teleprompterKnobSize: CGFloat = 50
    static let teleprompterKnobIconSize: CGFloat = 18
    static let teleprompterKnobTravel: CGFloat = 16
    static let teleprompterEditorTopInset: CGFloat = 8
    static let teleprompterRemoteWidthFraction: CGFloat = 0.3
    static let teleprompterRemoteAxisInset: CGFloat = 26
    static let teleprompterRemoteCornerInset: CGFloat = 4
    static let teleprompterRemoteCornerHitSize: CGFloat = 26
    /// Центр боковых стрелок пульта: на одной линии с центром угловых кнопок.
    static let teleprompterRemoteSideArrowInset: CGFloat =
        teleprompterRemoteCornerInset + teleprompterRemoteCornerHitSize / 2
    /// Горизонтальная ось пульта доходит под боковые стрелки.
    static let teleprompterRemoteSideAxisInset: CGFloat =
        teleprompterRemoteSideArrowInset - 7
    /// Увеличенная зона нажатия кнопки из шести точек: перекрывает все точки.
    static let teleprompterDotsHitSize: CGFloat = 46
    /// Высота строки повёрнутого текста (дата/время в ландшафте).
    static let statusLabelsLandscapeTextHeight: CGFloat = 13
    /// Ширина белой рамки фронтальной подсветки по бокам экрана.
    static let frontLightBorderWidth: CGFloat = 20
    static let frontLightTransitionDuration: TimeInterval = 0.18
    static let pointerMarkerSize: CGFloat = 52
    static let pointerMarkerPulseScale: CGFloat = 1.08
    static let pointerMarkerPulseDuration: TimeInterval = 0.55
    /// Пульсация руки: ход вниз, микропауза, возврат вверх с ускорением.
    static let pointerBobDistance: CGFloat = 5
    static let pointerBobDownDuration: TimeInterval = 0.32
    static let pointerBobPause: TimeInterval = 0.12
    static let pointerBobUpDuration: TimeInterval = 0.28
    static var pointerBobCycle: TimeInterval {
        pointerBobDownDuration + pointerBobPause + pointerBobUpDuration + 0.25
    }
    /// Во сколько раз толще обводка руки в готовом файле, чтобы она читалась как залитая.
    static let pointerMarkerMediaStrokeScale: CGFloat = 2.6
    /// Толщина красной обводки руки на экране.
    static let pointerMarkerOutlineWidth: CGFloat = 1.4
    static let pointerMarkerEdgeInset: CGFloat = 20
    static let pointerIconSize: CGFloat = 21
    static let focusTapMovementThreshold: CGFloat = 12
    /// Зона у краёв кадра, где касание не наводит фокус (защита от промахов по кнопкам).
    static let focusEdgeExclusion: CGFloat = 9
    static let focusLockLongPressDuration: TimeInterval = 0.55
    static let focusIndicatorDuration: TimeInterval = 2
    static let focusReticleSize: CGFloat = 76
    static let focusReticleStrokeWidth: CGFloat = 1.5
    static let focusReticleCornerRadius: CGFloat = 14
    static let focusLockFontSize: CGFloat = 10
    static let focusLockHorizontalPadding: CGFloat = 7
    static let focusLockVerticalPadding: CGFloat = 4
    static let focusLockVerticalOffset: CGFloat = 15
    static let exposureSunSize: CGFloat = 17
    static let exposureSunHitSize: CGFloat = 32
    static let exposureIndicatorXOffset: CGFloat = 62
    static let exposureValueFontSize: CGFloat = 10
    static let exposureArrowFontSize: CGFloat = 9
    /// Ход пальца (в точках) на весь диапазон компенсации экспозиции.
    static let exposureSwipeTravel: CGFloat = 460
    /// Отступ значения EV от центра квадратика фокуса.
    static let exposureValueVerticalOffset: CGFloat = 48
    static let zoomLongPressDuration: Double = 0.45
    static let minimumZoomPreset: Double = 0.5
    static let maximumZoomPreset: Double = 5
    static let zoomAdjustmentStep: Double = 0.1
    static let zoomPresetTolerance: CGFloat = 0.05
    static let zoomControlRowSpacing: CGFloat = 8
    static let zoomAdjusterRowSpacing: CGFloat = 6
    static let zoomAdjusterItemSpacing: CGFloat = 8
    static let zoomAdjusterIconSize: CGFloat = 14
    static let zoomAdjusterButtonSize: CGFloat = 24
    static let zoomReadoutFontSize: CGFloat = 12
    static let zoomAdjusterHorizontalPadding: CGFloat = 10
    static let zoomAdjusterVerticalPadding: CGFloat = 8
    static let zoomAdjusterMaximumWidth: CGFloat = 270
    static let zoomTrackThickness: CGFloat = 3
    static let zoomThumbSize: CGFloat = 16
    static let zoomDragPointsPerUnit: CGFloat = 55
    static let zoomDragMovementThreshold: CGFloat = 2
    static let zoomControlFixedHeight: CGFloat = 46
    static let zoomAutoHideDelay: TimeInterval = 2.5
    static let zoomAdjusterCornerRadius: CGFloat = 16
    static let zoomControlBottomPadding: CGFloat = 8
    static let gridLineColor = Color.white.opacity(0.5)
    static let gridLineWidth: CGFloat = 1
    static let gridDivisions: CGFloat = 3
    static let aspectGuideLine = Color.white.opacity(0.75)
    static let aspectGuideDash: CGFloat = 6
    static let aspectGuideStrokeWidth: CGFloat = 1
    static let zoomControlBottomOffset: CGFloat = 22
    static let paletteTopMinimum: CGFloat = 48
    static let paletteYOffset: CGFloat = 55
    static let filterSelectionDuration: TimeInterval = 0.25
    static let rotationDuration: TimeInterval = 0.24
    static let stateTransitionDuration: TimeInterval = 0.18
    static let pressedTransitionDuration: TimeInterval = 0.16
    static let iconScale: CGFloat = 0.53
    static let lineWidth: CGFloat = 1.55
}

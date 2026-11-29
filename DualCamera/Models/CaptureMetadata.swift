import AVFoundation
import CoreLocation
import ImageIO
import Photos
import UIKit
import UniformTypeIdentifiers

/// Модель устройства и его аппаратный идентификатор.
enum DeviceHardware {
    /// Например, «iPhone 12» для идентификатора `iPhone13,2`.
    static var modelName: String {
        friendlyName(for: identifier) ?? UIDevice.current.model
    }

    /// Аппаратный идентификатор вида `iPhone13,2`.
    static var identifier: String {
        var info = utsname()
        uname(&info)
        return withUnsafeBytes(of: &info.machine) { buffer in
            let bytes = buffer.prefix { $0 != 0 }
            return String(decoding: bytes, as: UTF8.self)
        }
    }

    static var softwareVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "—"
        let build = info?["CFBundleVersion"] as? String ?? "—"
        return "DualCamera \(version) (\(build))"
    }

    private static func friendlyName(for identifier: String) -> String? {
        let names: [String: String] = [
            "iPhone10,1": "iPhone 8", "iPhone10,4": "iPhone 8",
            "iPhone10,2": "iPhone 8 Plus", "iPhone10,5": "iPhone 8 Plus",
            "iPhone10,3": "iPhone X", "iPhone10,6": "iPhone X",
            "iPhone11,2": "iPhone XS", "iPhone11,4": "iPhone XS Max", "iPhone11,6": "iPhone XS Max",
            "iPhone11,8": "iPhone XR",
            "iPhone12,1": "iPhone 11", "iPhone12,3": "iPhone 11 Pro", "iPhone12,5": "iPhone 11 Pro Max",
            "iPhone12,8": "iPhone SE (2)", 
            "iPhone13,1": "iPhone 12 mini", "iPhone13,2": "iPhone 12",
            "iPhone13,3": "iPhone 12 Pro", "iPhone13,4": "iPhone 12 Pro Max",
            "iPhone14,4": "iPhone 13 mini", "iPhone14,5": "iPhone 13",
            "iPhone14,2": "iPhone 13 Pro", "iPhone14,3": "iPhone 13 Pro Max",
            "iPhone14,6": "iPhone SE (3)", "iPhone14,7": "iPhone 14", "iPhone14,8": "iPhone 14 Plus",
            "iPhone15,2": "iPhone 14 Pro", "iPhone15,3": "iPhone 14 Pro Max",
            "iPhone15,4": "iPhone 15", "iPhone15,5": "iPhone 15 Plus",
            "iPhone16,1": "iPhone 15 Pro", "iPhone16,2": "iPhone 15 Pro Max",
            "iPhone17,3": "iPhone 16", "iPhone17,4": "iPhone 16 Plus",
            "iPhone17,1": "iPhone 16 Pro", "iPhone17,2": "iPhone 16 Pro Max"
        ]
        return names[identifier]
    }
}

/// Данные о съёмке, которые записываются в EXIF фото и метаданные видео.
struct CaptureMetadata {
    var date = Date()
    var latitude: Double?
    var longitude: Double?
    var altitude: Double?
    var horizontalAccuracy: Double?

    var deviceMake = "Apple"
    var deviceModel = DeviceHardware.modelName
    var hardwareIdentifier = DeviceHardware.identifier
    var software = DeviceHardware.softwareVersion

    /// Имя модуля: «Широкоугольная камера», «Телефотокамера» и т. п.
    var lensName = ""
    /// Строка в стиле приложения «Камера»: «Широкоугольная камера — 26 мм ƒ1.6».
    var lensModel = ""

    var iso: Double?
    var exposureDuration: Double?
    var aperture: Double?
    var focalLength: Double?
    var focalLength35mm: Double?

    var whiteBalanceAuto = true
    var whiteBalanceKelvin: Int?
    var flashFired = false
    var isFrontCamera = false

    var pixelWidth = 0
    var pixelHeight = 0
    /// Подпись приложения в метаданных.
    static let creatorIdentifier = "DualCamera"

    /// Штатная ориентация кадра: 1 — альбомная (горизонтальная), 6 — портретная.
    var orientationValue = 1

    /// Подпись модуля в стиле приложения «Камера».
    var lensDescription: String {
        var text = lensName.isEmpty ? "Камера" : lensName
        var tail: [String] = []
        if let focalLength35mm {
            tail.append("\(Int(focalLength35mm.rounded())) мм")
        } else if let focalLength {
            tail.append(String(format: "%.1f мм", focalLength))
        }
        if let aperture {
            tail.append(String(format: "ƒ%.1f", aperture))
        }
        if !tail.isEmpty {
            text += " — " + tail.joined(separator: " ")
        }
        return text
    }

    /// Собирает метаданные из EXIF-словаря захваченного кадра (`AVCapturePhoto.metadata`).
    mutating func mergePhotoMetadata(_ metadata: [String: Any]) {
        guard let exif = metadata[kCGImagePropertyExifDictionary as String] as? [String: Any] else {
            return
        }
        if let value = exif[kCGImagePropertyExifFNumber as String] as? NSNumber {
            aperture = value.doubleValue
        }
        if let value = exif[kCGImagePropertyExifExposureTime as String] as? NSNumber {
            let seconds = value.doubleValue
            exposureDuration = seconds > 1 ? seconds : seconds
        }
        if let values = exif[kCGImagePropertyExifISOSpeedRatings as String] as? [NSNumber],
           let first = values.first {
            iso = first.doubleValue
        }
        if let value = exif[kCGImagePropertyExifFocalLength as String] as? NSNumber {
            focalLength = value.doubleValue
        }
        if let value = exif[kCGImagePropertyExifFocalLenIn35mmFilm as String] as? NSNumber {
            focalLength35mm = value.doubleValue
        }
        if let value = exif[kCGImagePropertyExifWhiteBalance as String] as? NSNumber {
            whiteBalanceAuto = value.intValue == 0
        }
        if let value = exif[kCGImagePropertyExifFlash as String] as? NSNumber {
            flashFired = value.intValue & 0x1 == 1
        }
        if lensModel.isEmpty,
           let value = exif[kCGImagePropertyExifLensModel as String] as? String {
            lensModel = value
        }
        if let dateString = exif[kCGImagePropertyExifDateTimeOriginal as String] as? String,
           let parsed = CaptureMetadata.exifFormatter.date(from: dateString) {
            date = parsed
        }
    }

    /// EXIF-словарь для сохранения фото.
    var imageProperties: [CFString: Any] {
        var exif: [CFString: Any] = [
            kCGImagePropertyExifDateTimeOriginal: exifDateString,
            kCGImagePropertyExifDateTimeDigitized: exifDateString,
            kCGImagePropertyExifColorSpace: 1,
            kCGImagePropertyExifWhiteBalance: whiteBalanceAuto ? 0 : 1,
            kCGImagePropertyExifFlash: flashFired ? 0x19 : 0x0,
            kCGImagePropertyExifPixelXDimension: pixelWidth,
            kCGImagePropertyExifPixelYDimension: pixelHeight
        ]
        if let iso { exif[kCGImagePropertyExifISOSpeedRatings] = [Int(iso.rounded())] }
        if let exposureDuration { exif[kCGImagePropertyExifExposureTime] = exposureDuration }
        if let aperture { exif[kCGImagePropertyExifFNumber] = aperture }
        if let focalLength { exif[kCGImagePropertyExifFocalLength] = focalLength }
        if let focalLength35mm { exif[kCGImagePropertyExifFocalLenIn35mmFilm] = Int(focalLength35mm.rounded()) }
        if !lensModel.isEmpty { exif[kCGImagePropertyExifLensModel] = lensModel }

        var tiff: [CFString: Any] = [
            kCGImagePropertyTIFFMake: deviceMake,
            kCGImagePropertyTIFFModel: deviceModel,
            kCGImagePropertyTIFFSoftware: software,
            kCGImagePropertyTIFFDateTime: exifDateString,
            kCGImagePropertyTIFFOrientation: orientationValue
        ]
        tiff[kCGImagePropertyTIFFImageDescription] = Self.creatorIdentifier

        var properties: [CFString: Any] = [
            kCGImagePropertyExifDictionary: exif,
            kCGImagePropertyTIFFDictionary: tiff,
            kCGImagePropertyOrientation: orientationValue,
            kCGImagePropertyPixelWidth: pixelWidth,
            kCGImagePropertyPixelHeight: pixelHeight
        ]
        if let gps = gpsProperties {
            properties[kCGImagePropertyGPSDictionary] = gps
        }
        return properties
    }

    var gpsProperties: [CFString: Any]? {
        guard let latitude, let longitude else { return nil }
        var gps: [CFString: Any] = [
            kCGImagePropertyGPSLatitudeRef: latitude >= 0 ? "N" : "S",
            kCGImagePropertyGPSLatitude: abs(latitude),
            kCGImagePropertyGPSLongitudeRef: longitude >= 0 ? "E" : "W",
            kCGImagePropertyGPSLongitude: abs(longitude)
        ]
        if let altitude {
            gps[kCGImagePropertyGPSAltitudeRef] = altitude < 0 ? 1 : 0
            gps[kCGImagePropertyGPSAltitude] = abs(altitude)
        }
        if let horizontalAccuracy {
            gps[kCGImagePropertyGPSHPositioningError] = horizontalAccuracy
        }
        gps[kCGImagePropertyGPSTimeStamp] = isoTimeString
        gps[kCGImagePropertyGPSDateStamp] = gpsDateString
        gps[kCGImagePropertyGPSMapDatum] = "WGS-84"
        return gps
    }

    /// Метаданные контейнера видео (QuickTime).
    var videoMetadataItems: [AVMutableMetadataItem] {
        var items: [AVMutableMetadataItem] = []
        func add(_ identifier: AVMetadataIdentifier, _ value: String) {
            guard !value.isEmpty else { return }
            let item = AVMutableMetadataItem()
            item.identifier = identifier
            item.dataType = kCMMetadataBaseDataType_UTF8 as String
            item.value = value as NSString
            items.append(item)
        }
        add(.commonIdentifierCreationDate, iso8601String)
        add(.commonIdentifierSoftware, software)
        add(.quickTimeMetadataMake, deviceMake)
        add(.quickTimeMetadataModel, Self.creatorIdentifier)
        add(.quickTimeMetadataSoftware, software)
        if let latitude, let longitude {
            let altitude = self.altitude ?? 0
            add(.quickTimeMetadataLocationISO6709,
                String(format: "%+.4f%+.4f%+.3f/", latitude, longitude, altitude))
        }
        return items
    }

    /// ISO6709-строка для аудио/видео-метаданных.
    var iso6709Location: String? {
        guard let latitude, let longitude else { return nil }
        return String(format: "%+.4f%+.4f%+.3f/", latitude, longitude, altitude ?? 0)
    }

    // MARK: - Форматирование

    private static let exifFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy:MM:dd HH:mm:ss"
        return formatter
    }()

    private static let gpsDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy:MM:dd"
        return formatter
    }()

    private static let gpsTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()

    private static let isoFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    private var exifDateString: String { Self.exifFormatter.string(from: date) }
    private var gpsDateString: String { Self.gpsDateFormatter.string(from: date) }
    private var isoTimeString: String { Self.gpsTimeFormatter.string(from: date) }
    private var iso8601String: String { Self.isoFormatter.string(from: date) }

    /// Имя файла в стиле системного приложения: `DualCamera_20261129_185844`.
    var fileBaseName: String { "DualCamera_" + Self.fileNameFormatter.string(from: date) }

    private static let fileNameFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyyMMdd_HHmmss"
        return formatter
    }()
}

/// Потокобезопасный доступ к последней геопозиции устройства.
final class LocationProvider: NSObject, CLLocationManagerDelegate {
    static let shared = LocationProvider()

    private let manager = CLLocationManager()

    private(set) var location: CLLocation?

    private override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }

    func start() {
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.startUpdatingLocation()
        default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        guard status == .authorizedWhenInUse || status == .authorizedAlways else { return }
        manager.startUpdatingLocation()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let latest = locations.last
        location = latest
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}

/// Запись фото в медиатеку с полноценным EXIF.
enum PhotoMetadataExporter {
    enum ExportError: LocalizedError {
        case encodingFailed
        case saveFailed(String)

        var errorDescription: String? {
            switch self {
            case .encodingFailed: return "Не удалось подготовить снимок с метаданными."
            case .saveFailed(let message): return message
            }
        }
    }

    static func save(_ image: UIImage, metadata: CaptureMetadata) throws {
        var snapshot = metadata
        snapshot.pixelWidth = image.cgImage?.width ?? Int(image.size.width * image.scale)
        snapshot.pixelHeight = image.cgImage?.height ?? Int(image.size.height * image.scale)
        // Пиксели снимка уже развёрнуты по штатной ориентации.
        snapshot.orientationValue = 1

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(snapshot.fileBaseName).jpg")
        defer { try? FileManager.default.removeItem(at: url) }

        guard let data = image.jpegData(compressionQuality: 0.96),
              let source = CGImageSourceCreateWithData(data as CFData, nil),
              let cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil),
              let destination = CGImageDestinationCreateWithURL(url as CFURL,
                                                               UTType.jpeg.identifier as CFString,
                                                               1,
                                                               nil) else {
            throw ExportError.encodingFailed
        }
        CGImageDestinationAddImage(destination, cgImage, snapshot.imageProperties as CFDictionary)
        guard CGImageDestinationFinalize(destination) else {
            throw ExportError.encodingFailed
        }

        let semaphore = DispatchSemaphore(value: 0)
        var failure: String?
        PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.creationRequestForAssetFromImage(atFileURL: url)
        } completionHandler: { success, error in
            if !success {
                failure = error?.localizedDescription ?? "Не удалось сохранить фото."
            }
            semaphore.signal()
        }
        semaphore.wait()
        if let failure {
            throw ExportError.saveFailed(failure)
        }
    }
}

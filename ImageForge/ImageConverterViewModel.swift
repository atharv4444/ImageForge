//
//  ImageConverterViewModel.swift
//  ImageForge
//
//  Created by Atharv Singh Baghel on 02/05/26.
//

import Combine
import Photos
import PhotosUI
import SwiftUI

enum OutputFormat: String, CaseIterable, Identifiable {
    case jpg = "JPG"
    case png = "PNG"
    case heic = "HEIC"

    var id: String { rawValue }

    var fileExtension: String {
        switch self {
        case .jpg: "jpg"
        case .png: "png"
        case .heic: "heic"
        }
    }

    var smartSuggestion: String {
        switch self {
        case .jpg: "Best for smaller file size"
        case .png: "Best for transparency"
        case .heic: "Best for Apple ecosystem efficiency"
        }
    }
}

enum ResizeOption: CaseIterable, Identifiable {
    case original
    case width1080
    case width720
    case custom

    var id: String { title }

    var title: String {
        switch self {
        case .original: "Original"
        case .width1080: "1080 px"
        case .width720: "720 px"
        case .custom: "Custom"
        }
    }

    var subtitle: String {
        switch self {
        case .original: "Keep native dimensions"
        case .width1080: "Great for high quality sharing"
        case .width720: "Compact and lightweight"
        case .custom: "Enter a precise width"
        }
    }

    func targetWidth(from customText: String) -> CGFloat? {
        switch self {
        case .original:
            nil
        case .width1080:
            1080
        case .width720:
            720
        case .custom:
            customText.trimmedPositiveNumber.map { CGFloat($0) }
        }
    }
}

struct ConvertedAsset: Identifiable {
    let id = UUID()
    let previewImage: UIImage
    let data: Data
    let format: OutputFormat
    let url: URL

    var details: String {
        let byteCount = ByteCountFormatter.string(fromByteCount: Int64(data.count), countStyle: .file)
        return "\(format.rawValue) - \(Int(previewImage.size.width)) x \(Int(previewImage.size.height)) - \(byteCount)"
    }
}

@MainActor
final class ImageConverterViewModel: ObservableObject {
    @Published var selectedPhotoItem: PhotosPickerItem? {
        didSet {
            Task {
                await loadSelectedImage()
            }
        }
    }

    @Published var selectedImage: UIImage?
    @Published var selectedFormat: OutputFormat = .jpg
    @Published var selectedResizeOption: ResizeOption = .original
    @Published var customWidthText = ""
    @Published var compressionQuality = 0.82
    @Published var convertedAsset: ConvertedAsset?
    @Published var isConverting = false
    @Published var isShareSheetPresented = false
    @Published var isAlertPresented = false
    @Published var alertMessage = ""
    @Published var toastMessage: String?

    private let processingService = ImageProcessingService()

    var canConvert: Bool {
        selectedImage != nil && !isConverting
    }

    var compressionPercentage: String {
        "\(Int(compressionQuality * 100))%"
    }

    var originalImageDetails: String {
        guard let selectedImage else { return "No image selected" }
        return "\(Int(selectedImage.size.width)) x \(Int(selectedImage.size.height))"
    }

    func loadSelectedImage() async {
        guard let selectedPhotoItem else { return }

        do {
            guard let data = try await selectedPhotoItem.loadTransferable(type: Data.self),
                  let image = UIImage(data: data) else {
                showAlert("That image could not be loaded. Please try another photo.")
                return
            }

            withAnimation(.easeInOut(duration: 0.26)) {
                selectedImage = image.normalizedForProcessing()
                convertedAsset = nil
            }
        } catch {
            showAlert("Unable to import the selected image.")
        }
    }

    func convertImage() async {
        guard let selectedImage else {
            showAlert("Select an image before converting.")
            return
        }

        if selectedResizeOption == .custom && selectedResizeOption.targetWidth(from: customWidthText) == nil {
            showAlert("Enter a valid custom width.")
            return
        }

        isConverting = true
        defer { isConverting = false }

        do {
            let result = try processingService.convert(
                image: selectedImage,
                format: selectedFormat,
                resizeWidth: selectedResizeOption.targetWidth(from: customWidthText),
                compressionQuality: CGFloat(compressionQuality)
            )

            let url = try processingService.writeTemporaryFile(
                data: result.data,
                format: selectedFormat
            )

            withAnimation(.spring(response: 0.4, dampingFraction: 0.82)) {
                convertedAsset = ConvertedAsset(
                    previewImage: result.previewImage,
                    data: result.data,
                    format: selectedFormat,
                    url: url
                )
            }
        } catch {
            showAlert(error.localizedDescription)
        }
    }

    func saveConvertedImageToPhotos() async {
        guard let image = convertedAsset?.previewImage else {
            showAlert("Convert an image before saving.")
            return
        }

        do {
            try await requestPhotoSaveAccess()
            try await saveToPhotoLibrary(image)
            showToast("Saved to Photos")
        } catch {
            showAlert(error.localizedDescription)
        }
    }

    private func requestPhotoSaveAccess() async throws {
        let currentStatus = PHPhotoLibrary.authorizationStatus(for: .addOnly)

        switch currentStatus {
        case .authorized, .limited:
            return
        case .notDetermined:
            let newStatus = await requestAddOnlyAuthorization()
            if newStatus == .authorized || newStatus == .limited { return }
            throw ImageProcessingError.photoAccessDenied
        default:
            throw ImageProcessingError.photoAccessDenied
        }
    }

    private func requestAddOnlyAuthorization() async -> PHAuthorizationStatus {
        await withCheckedContinuation { continuation in
            PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
                continuation.resume(returning: status)
            }
        }
    }

    private func saveToPhotoLibrary(_ image: UIImage) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAsset(from: image)
            } completionHandler: { success, error in
                if let error {
                    continuation.resume(throwing: error)
                } else if success {
                    continuation.resume()
                } else {
                    continuation.resume(throwing: ImageProcessingError.saveFailed)
                }
            }
        }
    }

    private func showAlert(_ message: String) {
        alertMessage = message
        isAlertPresented = true
    }

    private func showToast(_ message: String) {
        withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) {
            toastMessage = message
        }

        Task {
            try? await Task.sleep(for: .seconds(2))
            withAnimation(.easeOut(duration: 0.22)) {
                toastMessage = nil
            }
        }
    }
}

private extension String {
    var trimmedPositiveNumber: Double? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        guard let value = Double(trimmed), value > 0 else { return nil }
        return value
    }
}

private extension UIImage {
    func normalizedForProcessing() -> UIImage {
        guard imageOrientation != .up else { return self }

        let format = UIGraphicsImageRendererFormat.default()
        format.scale = scale
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            draw(in: CGRect(origin: .zero, size: size))
        }
    }
}

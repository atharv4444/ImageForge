//
//  ImageProcessingService.swift
//  ImageForge
//
//  Created by Atharv Singh Baghel on 02/05/26.
//

import ImageIO
import SwiftUI
import UniformTypeIdentifiers

struct ConversionResult {
    let previewImage: UIImage
    let data: Data
}

enum ImageProcessingError: LocalizedError {
    case conversionFailed
    case heicUnsupported
    case photoAccessDenied
    case saveFailed

    var errorDescription: String? {
        switch self {
        case .conversionFailed:
            "Image conversion failed. Please try another image or format."
        case .heicUnsupported:
            "HEIC export is not available on this device."
        case .photoAccessDenied:
            "Photo Library access is needed to save your converted image."
        case .saveFailed:
            "The image could not be saved to Photos."
        }
    }
}

final class ImageProcessingService {
    func convert(
        image: UIImage,
        format: OutputFormat,
        resizeWidth: CGFloat?,
        compressionQuality: CGFloat
    ) throws -> ConversionResult {
        let preparedImage = resizeWidth
            .flatMap { resize(image: image, targetWidth: $0) }
            ?? image

        let data: Data
        switch format {
        case .jpg:
            guard let jpegData = preparedImage.jpegData(compressionQuality: compressionQuality) else {
                throw ImageProcessingError.conversionFailed
            }
            data = jpegData
        case .png:
            guard let pngData = preparedImage.pngData() else {
                throw ImageProcessingError.conversionFailed
            }
            data = pngData
        case .heic:
            data = try heicData(from: preparedImage, compressionQuality: compressionQuality)
        }

        let previewImage = UIImage(data: data) ?? preparedImage
        return ConversionResult(previewImage: previewImage, data: data)
    }

    func writeTemporaryFile(data: Data, format: OutputFormat) throws -> URL {
        let fileName = "ImageForge-\(UUID().uuidString).\(format.fileExtension)"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        try data.write(to: url, options: [.atomic])
        return url
    }

    private func resize(image: UIImage, targetWidth: CGFloat) -> UIImage? {
        guard targetWidth > 0, image.size.width > targetWidth else { return image }

        let aspectRatio = image.size.height / image.size.width
        let targetSize = CGSize(width: targetWidth, height: targetWidth * aspectRatio)
        let rendererFormat = UIGraphicsImageRendererFormat.default()
        rendererFormat.scale = 1

        return UIGraphicsImageRenderer(size: targetSize, format: rendererFormat).image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
    }

    // HEIC requires ImageIO because UIImage has no one-line heicData API.
    private func heicData(from image: UIImage, compressionQuality: CGFloat) throws -> Data {
        guard let cgImage = image.cgImage else {
            throw ImageProcessingError.conversionFailed
        }

        let mutableData = NSMutableData()
        let typeIdentifier = UTType.heic.identifier as CFString

        guard let destination = CGImageDestinationCreateWithData(mutableData, typeIdentifier, 1, nil) else {
            throw ImageProcessingError.heicUnsupported
        }

        let options = [
            kCGImageDestinationLossyCompressionQuality: compressionQuality
        ] as CFDictionary

        CGImageDestinationAddImage(destination, cgImage, options)

        guard CGImageDestinationFinalize(destination) else {
            throw ImageProcessingError.conversionFailed
        }

        return mutableData as Data
    }
}

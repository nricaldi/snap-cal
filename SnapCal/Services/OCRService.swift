import Foundation
import UIKit
@preconcurrency import Vision

struct OCRService {
    enum OCRServiceError: LocalizedError {
        case unsupportedImage

        var errorDescription: String? {
            switch self {
            case .unsupportedImage:
                return "The selected image could not be processed."
            }
        }
    }

    func extractText(from image: UIImage) async throws -> String {
        guard let cgImage = image.cgImage ?? renderedCGImage(from: image) else {
            throw OCRServiceError.unsupportedImage
        }

        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true

        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        try handler.perform([request])

        let observations = request.results ?? []
        let orderedLines = observations.sorted {
            if abs($0.boundingBox.midY - $1.boundingBox.midY) > 0.02 {
                return $0.boundingBox.midY > $1.boundingBox.midY
            }
            return $0.boundingBox.minX < $1.boundingBox.minX
        }

        return orderedLines
            .compactMap { $0.topCandidates(1).first?.string }
            .joined(separator: "\n")
    }

    private func renderedCGImage(from image: UIImage) -> CGImage? {
        let renderer = UIGraphicsImageRenderer(size: image.size)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }.cgImage
    }
}

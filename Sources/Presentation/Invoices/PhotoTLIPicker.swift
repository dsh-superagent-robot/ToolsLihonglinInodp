// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI
import UIKit

struct CameraTLIPicker: UIViewControllerRepresentable {
    var onImageTLI: (UIImage) -> Void

    func makeCoordinator() -> CoordinatorTLI {
        CoordinatorTLI(onImageTLI: onImageTLI)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        picker.allowsEditing = false
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class CoordinatorTLI: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onImageTLI: (UIImage) -> Void
        init(onImageTLI: @escaping (UIImage) -> Void) { self.onImageTLI = onImageTLI }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let image = info[.originalImage] as? UIImage {
                onImageTLI(image)
            }
            picker.dismiss(animated: true)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            picker.dismiss(animated: true)
        }
    }
}

enum TLIImageCompressor {
    static func compressedTLIData(_ image: UIImage, maxEdge: CGFloat = 2000, quality: CGFloat = 0.8) -> Data? {
        let size = image.size
        let longest = max(size.width, size.height)
        let ratio = longest > maxEdge ? maxEdge / longest : 1
        let target = CGSize(width: size.width * ratio, height: size.height * ratio)
        let renderer = UIGraphicsImageRenderer(size: target)
        let resized = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        return resized.jpegData(compressionQuality: quality)
    }
}

import PhotosUI
import SwiftUI
import UIKit

/// Shared photo picker used by profile setup and the dog editor.
/// Picks from the photo library (no permission prompt needed — out-of-process
/// picker), downsizes, and hands back JPEG data ready for upload.
struct PhotoPickerField: View {
    let label: String
    @Binding var photoData: Data?
    var existingURL: String?
    var shape: PickerShape = .circle
    var size: CGFloat = 110

    enum PickerShape {
        case circle
        case rounded
    }

    @State private var selection: PhotosPickerItem?

    var body: some View {
        PhotosPicker(selection: $selection, matching: .images, photoLibrary: .shared()) {
            ZStack(alignment: .bottomTrailing) {
                preview
                Image(systemName: "camera.fill")
                    .font(.caption)
                    .foregroundStyle(.white)
                    .padding(7)
                    .background(PawTheme.accent, in: Circle())
                    .offset(x: 4, y: 4)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .onChange(of: selection) { _, item in
            guard let item else { return }
            Task {
                if let raw = try? await item.loadTransferable(type: Data.self) {
                    photoData = ImageProcessing.jpegData(from: raw)
                }
            }
        }
    }

    @ViewBuilder
    private var preview: some View {
        Group {
            if let photoData, let image = UIImage(data: photoData) {
                Image(uiImage: image).resizable().scaledToFill()
            } else if let existingURL, let url = URL(string: existingURL) {
                AsyncImage(url: url) { phase in
                    if case .success(let image) = phase {
                        image.resizable().scaledToFill()
                    } else {
                        placeholder
                    }
                }
            } else {
                placeholder
            }
        }
        .frame(width: size, height: size)
        .clipShape(clipShape)
    }

    private var clipShape: AnyShape {
        switch shape {
        case .circle: AnyShape(Circle())
        case .rounded: AnyShape(RoundedRectangle(cornerRadius: PawTheme.corner, style: .continuous))
        }
    }

    private var placeholder: some View {
        ZStack {
            Rectangle().fill(PawTheme.accent.opacity(0.15))
            Image(systemName: shape == .circle ? "person.fill" : "pawprint.fill")
                .font(.system(size: size * 0.35))
                .foregroundStyle(PawTheme.accent.opacity(0.6))
        }
    }
}

enum ImageProcessing {
    /// Downscales to a sane upload size and re-encodes as JPEG.
    static func jpegData(from raw: Data, maxDimension: CGFloat = 1200, quality: CGFloat = 0.8) -> Data? {
        guard let image = UIImage(data: raw) else { return nil }
        let largest = max(image.size.width, image.size.height)
        guard largest > maxDimension else { return image.jpegData(compressionQuality: quality) }

        let scale = maxDimension / largest
        let newSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: newSize, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
        return resized.jpegData(compressionQuality: quality)
    }
}

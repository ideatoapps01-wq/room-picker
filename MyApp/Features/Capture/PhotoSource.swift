import PhotosUI
import SwiftUI
import UIKit

/// Where photos come from, and how they're prepared.
/// Photos stay on the device; nothing here sends them anywhere.
enum PhotoSource {
    static var isCameraAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    /// Development and UI tests only: launch with `-useSamplePhoto` and
    /// "Take Photo" returns the bundled sample instead of opening the
    /// camera (the simulator has none). Missing in release builds.
    static var samplePhoto: UIImage? {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-useSamplePhoto") {
            return UIImage(named: "SampleRoom")
        }
        #endif
        return nil
    }

    /// Loads a photo chosen in the Photos picker.
    static func load(_ item: PhotosPickerItem) async -> UIImage? {
        guard let data = try? await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data) else { return nil }
        return await downscaled(image)
    }

    /// Shrinks big camera photos so they don't use lots of memory.
    /// 2048 px on the long side is plenty for the screen and sharing.
    static func downscaled(_ image: UIImage, maxSide: CGFloat = 2048) async -> UIImage {
        let pixels = CGSize(width: image.size.width * image.scale, height: image.size.height * image.scale)
        let factor = maxSide / max(pixels.width, pixels.height)
        guard factor < 1 else { return image }
        let target = CGSize(width: (pixels.width * factor).rounded(), height: (pixels.height * factor).rounded())
        return await image.byPreparingThumbnail(ofSize: target) ?? image
    }
}

/// The bottom bar for getting a photo: "Take Photo" plus a Photos
/// button. Without a camera it becomes a single "Choose Photo" button.
struct PhotoSourceBar: View {
    var takeTitle: LocalizedStringKey = "Take Photo"
    var onTakePhoto: () -> Void
    var onPicked: (UIImage) -> Void

    @State private var item: PhotosPickerItem?
    @State private var isLoading = false

    private var canTakePhoto: Bool {
        PhotoSource.isCameraAvailable || PhotoSource.samplePhoto != nil
    }

    var body: some View {
        HStack(spacing: Theme.Spacing.s) {
            if canTakePhoto {
                Button {
                    if let sample = PhotoSource.samplePhoto {
                        onPicked(sample)
                    } else {
                        onTakePhoto()
                    }
                } label: {
                    Label(takeTitle, systemImage: "camera.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .buttonStyle(.glassProminent)

                PhotosPicker(selection: $item, matching: .images) {
                    Label("Choose from Photos", systemImage: "photo.on.rectangle")
                        .labelStyle(.iconOnly)
                        .font(.headline)
                        .frame(maxHeight: .infinity)
                }
                .buttonStyle(.glass)
            } else {
                PhotosPicker(selection: $item, matching: .images) {
                    Label("Choose Photo", systemImage: "photo.on.rectangle")
                        .font(.headline)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .buttonStyle(.glassProminent)
            }
        }
        // Same height for both buttons (the glass styles pad differently).
        .fixedSize(horizontal: false, vertical: true)
        // Still large, but stops "Take Photo" wrapping onto two lines and
        // covering the list at the biggest accessibility sizes.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .disabled(isLoading)
        .overlay {
            if isLoading { ProgressView() }
        }
        .padding(.horizontal, Theme.Spacing.m)
        .padding(.bottom, Theme.Spacing.s)
        .task(id: item) {
            guard let item else { return }
            isLoading = true
            if let image = await PhotoSource.load(item) {
                onPicked(image)
            }
            self.item = nil
            isLoading = false
        }
    }
}

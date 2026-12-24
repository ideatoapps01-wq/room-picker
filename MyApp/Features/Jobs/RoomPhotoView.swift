import SwiftUI

/// Shows the user's room photo, filling the space it's given.
/// With no photo (previews, early testing) it falls back to the
/// "SampleRoom" image from Preview Content, then to a plain fill.
struct RoomPhotoView: View {
    var image: Image?

    var body: some View {
        Rectangle()
            .fill(.quaternary)
            .overlay {
                if let image = image ?? Self.sampleImage {
                    image
                        .resizable()
                        .scaledToFill()
                }
            }
            .clipped()
            .accessibilityElement()
            .accessibilityLabel("Your room photo")
            .accessibilityAddTraits(.isImage)
    }

    /// Development-only sample photo. Missing in release builds.
    private static var sampleImage: Image? {
        #if canImport(UIKit)
        if let uiImage = UIImage(named: "SampleRoom") {
            return Image(uiImage: uiImage)
        }
        #endif
        return nil
    }
}

#Preview {
    RoomPhotoView()
        .frame(height: 300)
}

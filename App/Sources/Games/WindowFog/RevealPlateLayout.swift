import Foundation

/// Window Fog fallback 400 × 300 vector plates. Extend the edge-to-edge background
/// bands on wide screens while keeping the subject full height and undistorted.
struct RevealPlateLayout {
    let subject: CGRect
    let background: CGRect

    init(art: CGSize, in rect: CGRect) {
        let width = art.width * rect.height / art.height
        subject = CGRect(x: rect.midX - width / 2, y: rect.minY, width: width, height: rect.height)
        background = rect
    }
}

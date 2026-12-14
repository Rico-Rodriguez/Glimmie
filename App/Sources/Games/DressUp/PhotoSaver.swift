import SwiftUI
import UIKit
import Photos

enum PhotoExportResult: Equatable {
    case saved, denied, restricted, limited, failed

    static func resolve(saved: Bool, permission: PHAuthorizationStatus) -> Self {
        if saved { return .saved }
        switch permission {
        case .denied: return .denied
        case .restricted: return .restricted
        case .limited: return .limited
        default: return .failed
        }
    }

    var title: String {
        switch self {
        case .saved: return "Saved to Photos"
        case .denied: return "Photos access is off"
        case .restricted: return "Photos access is restricted"
        case .limited: return "Copy not saved with limited access"
        case .failed: return "Couldn’t save a copy"
        }
    }

    var message: String {
        let kept = "The picture stays in Glimmie. "
        switch self {
        case .saved: return "A copy is in Photos. Your picture stays in Glimmie too."
        case .denied: return kept + "To try again, a grown-up can allow Glimmie to add photos in Settings."
        case .restricted: return kept + "A grown-up can check this device’s restrictions, or leave the picture here."
        case .limited: return kept + "A grown-up can check add-only access. You don’t need to share your whole library."
        case .failed: return kept + "A grown-up can check free space and try again later."
        }
    }
}

/// Saves a look as a portrait picture (good as a wallpaper), with its stickers and frame, to the Photos library.
enum PhotoSaver {
    static let size = CGSize(width: 1080, height: 1620)

    @MainActor
    static func image(for look: Look) -> UIImage? {
        let view = PhotoView(look: look)
            .frame(width: size.width, height: size.height)
        let r = ImageRenderer(content: view)
        r.scale = 1
        return r.uiImage
    }

    @MainActor
    static func save(image: UIImage, authorization: CaregiverPhotoGate.Authorization, completion: @escaping (PhotoExportResult) -> Void) {
        guard authorization.consume() else { completion(.failed); return }
        let permission = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        if permission == .denied || permission == .restricted {
            completion(.resolve(saved: false, permission: permission))
            return
        }
        // Limited read access is not a reason to block an add-only write.
        SaveTarget { saved in
            completion(.resolve(saved: saved, permission: PHPhotoLibrary.authorizationStatus(for: .addOnly)))
        }.start(image: image)
    }
}

private final class SaveTarget: NSObject {
    private static var active: [ObjectIdentifier: SaveTarget] = [:]
    private let completion: ((Bool) -> Void)?

    init(completion: ((Bool) -> Void)?) {
        self.completion = completion
        super.init()
    }

    func start(image: UIImage) {
        let key = ObjectIdentifier(self)
        Self.active[key] = self
        UIImageWriteToSavedPhotosAlbum(image, self, #selector(didFinish(_:error:contextInfo:)), nil)
    }

    @objc private func didFinish(_ image: UIImage, error: NSError?, contextInfo: UnsafeRawPointer?) {
        let key = ObjectIdentifier(self)
        Self.active.removeValue(forKey: key)
        let ok = (error == nil)
        DispatchQueue.main.async {
            self.completion?(ok)
        }
    }
}

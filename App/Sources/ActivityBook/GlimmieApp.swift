import SwiftUI
import WebKit

@main
struct GlimmieApp: App {
    var body: some Scene {
        WindowGroup {
            ActivityBookRoot()
                .statusBarHidden(true)
                .persistentSystemOverlays(.hidden)
                .defersSystemGestures(on: .bottom)
        }
    }
}

struct ActivityBookRoot: View {
    @Environment(\.scenePhase) private var phase
    @State private var coloring = ProcessInfo.processInfo.arguments.contains("-coloringDemo")
        || ProcessInfo.processInfo.arguments.contains("coloring") || BookState.entry == nil

    var body: some View {
        Group {
            if coloring {
                ColoringGameView { coloring = false }
            } else {
                BookHost { coloring = true }
                    .background(Color(hex: 0xFFF0CA).ignoresSafeArea())
            }
        }
        .onChange(of: phase) { newValue in
            if newValue != .active {
                NotificationCenter.default.post(name: Sound.pauseLoopsNotification, object: nil)
                GameStorage.flushAsyncSaves()
            }
        }
    }
}

// Only this small versioned snapshot crosses the bridge. Coloring keeps its own
// gallery, file names, undo stack and custom page library.
enum BookState {
    static let key = "glimmie.activityBook.v1"
    static let entry = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "ActivityBook")
    static let pages = ["dress", "stickers", "puzzle"]

    static func preview(_ page: String) -> URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("book-v1-\(page).jpg")
    }

    static func valid(_ data: Data) -> Bool {
        guard data.count < 128_000,
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              object["v"] as? Int == 1 else { return false }
        return true
    }
}

struct BookHost: UIViewRepresentable {
    let openColoring: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(openColoring) }

    func makeUIView(context: Context) -> WKWebView {
        Self.makeBrowser(coordinator: context.coordinator)
    }

    static func makeBrowser(coordinator: Coordinator) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.websiteDataStore = .nonPersistent()
        let controller = config.userContentController
        controller.add(coordinator, name: "book")
        let view = WKWebView(frame: .zero, configuration: config)
        view.navigationDelegate = coordinator
        view.scrollView.isScrollEnabled = false
        view.scrollView.contentInsetAdjustmentBehavior = .never
        view.isOpaque = false
        view.backgroundColor = .clear
        coordinator.load(view)
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {}

    static func dismantleUIView(_ view: WKWebView, coordinator: Coordinator) {
        view.configuration.userContentController.removeScriptMessageHandler(forName: "book")
        view.stopLoading()
    }

    @MainActor final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        private let openColoring: () -> Void
        init(_ action: @escaping () -> Void) { openColoring = action }

        func load(_ view: WKWebView) {
            guard let url = BookState.entry else { return }
            let controller = view.configuration.userContentController
            controller.removeAllUserScripts()
            let data = UserDefaults.standard.data(forKey: BookState.key) ?? Data()
            let json = BookState.valid(data) ? String(decoding: data, as: UTF8.self) : "null"
            let quoted = (try? JSONEncoder().encode(json)) ?? Data("\"null\"".utf8)
            let initial = "JSON.parse(\(String(decoding: quoted, as: UTF8.self)))"
            var covers: [String: String] = [:]
            for page in BookState.pages {
                if let bytes = try? Data(contentsOf: BookState.preview(page)) {
                    covers[page] = bytes.base64EncodedString()
                }
            }
            let gallery = ColoringGallery.shared
            // Pass flattened thumbnails only. Jigsaws cannot edit the original drawing.
            var drawings: [[String:String]] = []
            for art in gallery.items.prefix(8) {
                if let data = gallery.thumbnail(art.id)?.jpegData(compressionQuality: 0.9) {
                    drawings.append(["id": art.id, "jpeg": data.base64EncodedString()])
                }
            }
            let images = (try? JSONEncoder().encode(drawings)) ?? Data("[]".utf8)
            controller.addUserScript(WKUserScript(source: "window.bookGallery = \(String(decoding: images, as: UTF8.self));",
                injectionTime: .atDocumentStart, forMainFrameOnly: true))
            if let id = UserDefaults.standard.string(forKey: ColoringGameView.resumeKey),
               let thumb = gallery.thumbnail(id)?.jpegData(compressionQuality: 0.82) {
                covers["color"] = thumb.base64EncodedString()
            }
            let encoded = (try? JSONEncoder().encode(covers)) ?? Data("{}".utf8)
            let script = "window.bookInitial = \(initial); window.bookMuted = \(Sound.isMuted); window.bookCovers = \(String(decoding: encoded, as: UTF8.self));"
            controller.addUserScript(WKUserScript(source: script, injectionTime: .atDocumentStart, forMainFrameOnly: true))
            view.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }

        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { load(webView) }

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            let allowed = navigationAction.request.url?.standardizedFileURL == BookState.entry?.standardizedFileURL
            decisionHandler(allowed && navigationAction.targetFrame?.isMainFrame == true ? .allow : .cancel)
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.frameInfo.isMainFrame,
                  let body = message.body as? [String: Any], let action = body["action"] as? String else { return }
            switch action {
            case "coloring": openColoring()
            case "cover":
                guard let page = body["page"] as? String, BookState.pages.contains(page),
                      let web = message.webView, !web.bounds.isEmpty else { return }
                let bounds = web.bounds
                let width = min(bounds.width, bounds.height * 1.5)
                let height = width / 1.5
                let config = WKSnapshotConfiguration()
                config.rect = CGRect(x: bounds.midX - width / 2, y: bounds.midY - height / 2,
                                     width: width, height: height)
                config.snapshotWidth = 260
                web.takeSnapshot(with: config) { [weak web] image, _ in
                    let bytes = image?.jpegData(compressionQuality: 0.79)
                    if let bytes { try? bytes.write(to: BookState.preview(page), options: .atomic) }
                    let data = bytes?.base64EncodedString() ?? ""
                    web?.evaluateJavaScript("finishCover('\(page)','\(data)')", completionHandler: nil)
                }
            case "mute":
                if let value = body["value"] as? Bool, value != Sound.isMuted { Sound.shared.toggleMuted() }
            case "save":
                guard let json = body["value"] as? String else { return }
                let data = Data(json.utf8)
                if BookState.valid(data) { UserDefaults.standard.set(data, forKey: BookState.key) }
            default: break
            }
        }
    }
}

import SwiftUI
import XCTest
@testable import Glimmie

final class RefinementProofTests: XCTestCase {
    @MainActor
    func capture<V: View>(_ id: String, _ v: V, _ w: CGFloat = 1194, _ h: CGFloat = 834) throws {
        let r = ImageRenderer(content: v.frame(width: w, height: h))
        r.scale = 1
        var picture = r.uiImage
        if id.hasPrefix("tray") || id == "lobby" || id == "kitchen-3" || id == "exam" {
            let root = UIHostingController(rootView: v.frame(width: w, height: h).ignoresSafeArea())
            root.view.backgroundColor = .clear
            let rect = CGRect(x: 0, y: 0, width: w, height: h)
            let window = UIWindow(frame: rect)
            window.rootViewController = root
            window.isHidden = false
            root.view.frame = rect
            root.view.layoutIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(0.45))
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            picture = UIGraphicsImageRenderer(size: rect.size, format: format).image { _ in
                root.view.drawHierarchy(in: rect, afterScreenUpdates: true)
            }
            window.isHidden = true
        }
        let a = XCTAttachment(data: try XCTUnwrap(picture?.pngData()), uniformTypeIdentifier: "public.png")
        a.name = "proof-" + id + ".png"
        a.lifetime = .keepAlways
        add(a)
    }

    @MainActor
    func testScenes() throws {
        var save = VetClinicSave()
        save.visits["kitty"] = VetVisit(animal: "kitty", spots: [
            VetSpot(id: 0, ailment: .mud, anchor: "headR"),
            VetSpot(id: 1, ailment: .cold, anchor: "nose")
        ])
        let clinic = VetClinic(save: save, persist: false)
        try capture("lobby", VetLobbyView(clinic: clinic, onExit: {}, onPick: { _ in }))
        try capture("exam", VetExamView(clinic: clinic, animal: "kitty", onExit: {}, onBack: {}))
        try capture("room", UnpackingPlayView(roomID: .bedroom, tidyStore: TidyStore(), unpackingStore: UnpackingStore(),
                                              nextRoom: {}, levels: {}, exit: {}))
        for (i, level) in [TidyLevels.bookshelf1, TidyLevels.fridge2, TidyLevels.toys1].enumerated() {
            try capture("tidy-\(i)", TidyPlayView(level: level, roomIndex: 0, allowDemoPrefill: false,
                        store: TidyStore(), next: {}, levels: {}, replay: {}, shuffle: {}, exit: {}))
        }
        var order = BakeryOrder.random(customer: 6, seed: 11)
        order.kind = .cupcake
        order.topping = "top_strawberry"
        try capture("order", ShopView.proof(order, ready: false))
        try capture("serve", ShopView.proof(order, ready: true), 1800)
        for i in 0...3 {
            try capture("kitchen-\(i)", KitchenView(treat: .constant(order.picture), order: order, step: .constant(i),
                                                    onDone: { _ in }, onShop: {}))
        }
        try capture("menu", DressUpActivityHub(look: .starter, latestPhoto: nil, hasGalleryItems: false,
                                               close: {}, select: { _ in }), 1668)
        try capture("hand", Canvas { g, size in
            ArtPainter.fit(&g, box: BeautyWorld.handBox, into: size)
            CloseHand.drawHand(skin: DressUpArt.shared.skin[1], in: g)
            for i in [1, 3, 4] {
                CloseHand.drawPolish(i, cells: Array(repeating: 1, count: NailGrid.count),
                    colors: Array(repeating: RGB(hex: i == 1 ? "#8E9ED6" : "#D4829C"), count: NailGrid.count),
                    coats: 2, glitter: false, wet: 0, gems: [], t: 0, in: g)
            }
        }, 520, 650)
    }

    @MainActor
    func testWardrobe() throws {
        let art = DressUpArt.shared
        func ids(_ c: String) -> [String] { art.categories.first { $0.id == c }!.items }
        func pick(_ c: String, _ i: Int) -> String { let list = ids(c); return list[i % list.count] }
        for cat in ["dress", "top", "outer", "neck", "back", "hold", "hat"] {
            for (i, id) in ids(cat).enumerated() {
                var look = Look.starter
                look.skin = i % 8
                look.hair = i % 6
                for c in ["hairBack", "hairFront", "shoes", "socks"] { look.picks[c] = pick(c, i) }
                look.picks["hat"] = nil
                look.picks["dress"] = i % 2 == 0 ? "d_hearts" : "d_rainbow"
                if cat == "top" {
                    look.picks["dress"] = nil
                    look.picks["bottom"] = pick("bottom", i)
                }
                if cat == "back" || cat == "outer" {
                    look.picks["hold"] = i % 2 == 0 ? "p_balloon" : "p_wand"
                    look.picks["back"] = "w_fairy"
                }
                look.picks[cat] = id
                try capture(cat + "-" + id, DollView(look: look, box: DressUpView.stageBox), 308, 416)
            }
        }
        for cat in ["outer", "neck", "back"] {
            let store = LookStore()
            store.current.picks[cat] = pick(cat, 1)
            try capture("tray-" + cat, Tray(store: store, group: .constant(cat == "outer" ? "clothes" : "extras"),
                        cat: .constant(cat), onPick: {}), 480, 786)
        }
        for bg in ["bg_bedroom", "bg_park", "bg_candy"] {
            var look = Look.starter
            look.picks["dress"] = "d_hearts"
            look.picks["hat"] = "h_sunhat"
            look.picks["hairBack"] = "hb_drills"
            look.picks["back"] = "w_angel"
            look.picks["neck"] = "n_pearls"
            look.picks["hold"] = "p_balloon"
            look.pet = PetLook(kind: "bunny")
            try capture(bg, ZStack {
                SceneView(bg: bg)
                DollView(look: look, box: DressUpView.stageBox).frame(width: 540, height: 760)
            })
        }
    }
}

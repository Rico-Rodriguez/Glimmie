import SwiftUI
import UIKit
import XCTest
@testable import Glimmie

final class ColoringFlatTests: XCTestCase {
    private func kit() throws -> ColoringFlat {
        XCTAssertTrue(ColoringFlat.isAvailable, "Never accept a legacy-only render")
        return try XCTUnwrap(ColoringFlat.shared)
    }

    func testCompleteOrderedKit() throws {
        let art = try kit()
        let m = art.manifest
        XCTAssertEqual(m.schema, "glimmie.storybook-coloring.v1")
        XCTAssertEqual(m.validationErrors(), [])
        XCTAssertEqual(m.coverage["stickers"], ColoringVectorSticker.allCases.map { "sticker-" + $0.rawValue })
        XCTAssertEqual(m.coverage["tools"], ColoringTool.allCases.map { "tool-" + $0.rawValue })
        XCTAssertEqual(m.coverage["states"], ["tool-stamps-heart", "tool-stamps-star", "tool-stamps-sparkle"])
        XCTAssertEqual(m.coverage["code"], ["stamp-heart", "stamp-star", "stamp-sparkle", "twinkle"])
        XCTAssertEqual(m.items.count, 43)
        XCTAssertEqual(m.plates, ["plate-coloring-buttercup"])
        XCTAssertEqual(art.plate.cgImage?.width, 1536)
        XCTAssertEqual(art.plate.cgImage?.height, 1152)
    }

    func testGeometryAndSavedIDs() throws {
        let geo = try kit().manifest.geometry
        XCTAssertEqual(geo["box"], [-50,-50,100,100])
        XCTAssertEqual(geo["tray"], [58,4])
        XCTAssertEqual(geo["tool"], [62,5])
        XCTAssertEqual(geo["selector"], [54,6])
        XCTAssertEqual(geo["placed"], [150,0.35,4,8])
        XCTAssertEqual(geo["paper"], [1600,1200])
        XCTAssertEqual(geo["dieCut"], [11,8])
        XCTAssertEqual(ColoringVectorSticker.starStampTreasureID, "coloring/starStamp")
        XCTAssertEqual(ColoringVectorSticker.rainbowBrushTreasureID, "coloring/rainbowBrush")
        XCTAssertEqual(ColoringVectorStickers.sticker(for: "🦄"), .unicorn)
        XCTAssertEqual(ColoringVectorStickers.sticker(for: "❤️"), .heart)
        XCTAssertNil(ColoringVectorStickers.sticker(for: "not a known sticker"))
        XCTAssertEqual(ColoringPalette.colors.count, 24)
        XCTAssertEqual(ColoringPalette.colors[20], .hex(0x111111))
        XCTAssertEqual(ColoringPalette.colors.last, .white)
    }

    func testNoInkOrTintLeaks() throws {
        let m = try kit().manifest
        XCTAssertEqual(m.items.values.reduce(0) { $0 + $1.parts.count }, 322)
        for (id, item) in m.items {
            XCTAssertEqual(item.anchor, [0.5,0.5])
            XCTAssertEqual(item.fit, "contain")
            XCTAssertEqual(item.repo, [-50,-50,100,100])
            XCTAssertFalse(item.parts.isEmpty)
            let fixed = item.category == "stickers" || ["tool-eraser", "tool-rainbow", "tool-stickers"].contains(id)
            XCTAssertEqual(item.parts.contains { $0.tintRole == "paint" }, !fixed, id)
            for p in item.parts {
                XCTAssertFalse(try XCTUnwrap(StorybookPathParser.path(p.d)).isEmpty, id)
                XCTAssertFalse(Color.isNearBlack(storybookHex: p.fill), id)
                XCTAssertNil(p.stroke)
                XCTAssertNil(p.clip)
            }
        }
        for name in ["unicorn", "kitty", "bunny", "puppy", "butterfly"] {
            let item = try XCTUnwrap(m.items["sticker-" + name])
            XCTAssertEqual(item.parts.suffix(name == "butterfly" ? 4 : 2).filter { $0.fill == "#FDF8EE" }.count, 2)
        }
    }

    func testInvalidBundleIsRejectedWholesale() throws {
        let m = try kit().manifest
        var broken = m
        broken.schema += "-other"
        XCTAssertNil(ColoringFlat(validating: broken))
        broken = m
        broken.plates = []
        XCTAssertNil(ColoringFlat(validating: broken))
        broken = m
        broken.geometry["tray"] = [60,5]
        XCTAssertNil(ColoringFlat(validating: broken))
        for id in ["sticker-fairyGem", "tool-marker", "tool-stamps-star", "stamp-heart", "twinkle"] {
            broken = m
            broken.items.removeValue(forKey: id)
            XCTAssertNil(ColoringFlat(validating: broken), id)
        }
    }

    @MainActor
    private func proof(_ name: String, _ image: UIImage) {
        let attachment = XCTAttachment(image: image)
        attachment.name = "coloring-proof-" + name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    private func image<V: View>(_ view: V) throws -> UIImage {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        return try XCTUnwrap(renderer.uiImage)
    }

    @MainActor
    func testRealStudioAndTray() throws {
        _ = try kit()
        let studio = ColoringStudio(page: ColoringCatalog.blank)
        let end = Date().addingTimeInterval(15)
        while !studio.ready && Date() < end { RunLoop.main.run(until: Date().addingTimeInterval(0.05)) }
        let paper = try XCTUnwrap(studio.paper)
        studio.tool = .stickers
        studio.color = .hex(0x2FB8A6)
        paper.beginStroke(at: CGPoint(x: 300, y: 510), brush: .marker, color: studio.color, size: 48, stayInLines: false)
        paper.continueStroke(to: CGPoint(x: 1300, y: 700))
        paper.endStroke()
        studio.stickers = [
            ColorSticker(emoji: "🦄", x: 340, y: 410, scale: 2.6),
            ColorSticker(emoji: "kitty", x: 820, y: 370, scale: 2, angle: .pi/8),
            ColorSticker(emoji: "butterfly", x: 1270, y: 420, scale: 1.8),
            ColorSticker(emoji: "bunny", x: 650, y: 810, scale: 2.5),
            ColorSticker(emoji: "puppy", x: 930, y: 870, scale: 2.4)
        ]
        studio.selected = studio.stickers[1].id
        let before = studio.stickers
        // Use a real hosting view: ImageRenderer alone can't capture the
        // UIViewRepresentable drawing surface or lazy scrolling trays.
        let view = ColoringStudioView(studio: studio, onBack: {}, onDone: {})
        let active = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: active)
        window.frame = active.coordinateSpace.bounds
        window.rootViewController = UIHostingController(rootView: view)
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        window.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let scene = UIGraphicsImageRenderer(size: window.bounds.size, format: format).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        proof("studio", scene)
        // A disconnected host can produce a non-nil but entirely blank proof.
        let source = try XCTUnwrap(scene.cgImage)
        let preview = try XCTUnwrap(CGContext(data: nil, width: 32, height: 32, bitsPerComponent: 8,
                                            bytesPerRow: 32, space: CGColorSpaceCreateDeviceGray(),
                                            bitmapInfo: CGImageAlphaInfo.none.rawValue))
        preview.draw(source, in: CGRect(x: 0, y: 0, width: 32, height: 32))
        let pixels = try XCTUnwrap(preview.data).assumingMemoryBound(to: UInt8.self)
        XCTAssertGreaterThan(Set(UnsafeBufferPointer(start: pixels, count: 1024)).count, 8)
        XCTAssertEqual(studio.stickers, before)
        XCTAssertEqual(studio.selected, before[1].id)
        XCTAssertFalse(studio.hasEdits)
    }

    @MainActor
    func testAllStickersThroughTrayAndFlattenedPicture() throws {
        _ = try kit()
        let rows = ColoringVectorSticker.allCases
        let grid = VStack(spacing: 6) {
            ForEach(0..<5, id: \.self) { row in
                HStack(spacing: 6) {
                    ForEach(rows.dropFirst(row*6).prefix(6), id: \.rawValue) { id in
                        ColoringStickerArtView(id: id.rawValue, showShadow: false)
                            .padding(4).frame(width: 58, height: 58)
                            .background(Color.white, in: RoundedRectangle(cornerRadius: 16))
                    }
                }
            }
        }.padding(16).background(Color(hex: 0xFDF2CC))
        try proof("tray", image(grid))
        let stickers = rows.enumerated().map { index, kind in
            ColorSticker(emoji: kind.rawValue, x: 140 + Double(index % 6)*260,
                         y: 120 + Double(index/6)*235, angle: index.isMultiple(of: 2) ? 0 : .pi/8)
        }
        let color = try XCTUnwrap(ColoringPaper(lineArt: nil).makeImage())
        let flattened = ColoringRender.picture(color: color, page: ColoringCatalog.blank,
                                               stickers: stickers, width: 1600)
        XCTAssertEqual(flattened.size, CGSize(width: 1600, height: 1200))
        proof("placed", flattened)
    }

    @MainActor
    private func column(_ color: PaintColor, selected: Bool) -> some View {
        VStack(spacing: 5) {
            ForEach(ColoringTool.allCases, id: \.rawValue) { tool in
                GameDockTile(size: 62, selected: selected, tint: Theme.blush, cornerRadius: 18) {
                    ColoringToolIcon(tool: tool, color: color).padding(5)
                }
            }
        }
    }

    @MainActor
    func testToolsAndShapeStates() throws {
        _ = try kit()
        let colors: [PaintColor] = [.hex(0xFF4D4D), .hex(0x3C8DFF), .white, .hex(0x111111)]
        let grid = HStack(spacing: 12) {
            ForEach(colors.indices, id: \.self) { i in
                self.column(colors[i], selected: false)
                self.column(colors[i], selected: true)
            }
            VStack(spacing: 14) {
                ColoringIcon().frame(width: 200, height: 200)
                ForEach(colors.indices, id: \.self) { i in
                    HStack {
                        ForEach(ColoringStampShape.allCases, id: \.rawValue) { shape in
                            VStack {
                                ColoringToolIcon(tool: .stamps, color: colors[i], stampShape: shape)
                                    .frame(width: 52, height: 52)
                                StampShapeIcon(shape: shape, color: colors[i]).frame(width: 42, height: 42)
                            }
                        }
                    }
                }
            }
        }.padding(16).background(Color(hex: 0xFDF2CC))
        try proof("tools", image(grid))
    }

    @MainActor
    func testActualStampMasksAndContact() throws {
        let art = try kit()
        let paper = ColoringPaper(lineArt: nil)
        for (i, shape) in ColoringStampShape.allCases.enumerated() {
            paper.stampShape = shape
            for j in 0...2 {
                let color = ColoringPalette.colors[[0,6,8][j]]
                let size = ColoringPaper.sizes[j]
                let start = CGPoint(x: 100, y: 60 + 90*(3*i+j))
                paper.beginStroke(at: start, brush: .stamps, color: color, size: size, stayInLines: false)
                paper.continueStroke(to: CGPoint(x: 610, y: start.y))
                paper.endStroke()
                XCTAssertNotEqual(paper.pixel(100, Int(start.y)), PaintColor.white.packed)
                if shape == .heart && j == 2 {
                    // On the final paper, both lobes are above the narrow point.
                    func ink(_ offset: Int) -> Int {
                        (62...138).filter { paper.pixel($0, Int(start.y) + offset) != PaintColor.white.packed }.count
                    }
                    XCTAssertGreaterThan(ink(-18), ink(18))
                }
                let path = try XCTUnwrap(art.imprint(i % 3, center: start, size: size, rotation: 0))
                XCTAssertTrue(path.contains(start))
            }
        }
        let image = try XCTUnwrap(paper.makeImage())
        proof("impressions", UIImage(cgImage: try XCTUnwrap(image.cropping(to: CGRect(x: 0, y: 0, width: 680, height: 1110)))))
    }
}

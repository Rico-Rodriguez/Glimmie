import SwiftUI
import XCTest
@testable import Glimmie

/// The new art must be complete before *any* Pet Vet surface opts into it.
final class PetVetFlatTests: XCTestCase {
    private let repo = VetArt.shared

    private func flat() throws -> PetVetFlatArt {
        XCTAssertTrue(PetVetFlat.isAvailable)
        return try XCTUnwrap(PetVetFlatArt.shared, "bundled flat art must load, not fall back")
    }

    func testPickerSharesValidatedVectorsWithoutClinicPlateImages() throws {
        let picker = try XCTUnwrap(PetVetFlatArt.picker)
        for id in ["patient:puppy", "prop:bandage", "prop:bow0", "tool:stethoscope"] {
            XCTAssertFalse(picker.paths(item: id).isEmpty, id)
        }
        for plate in picker.manifest.plates.values {
            XCTAssertNil(picker.plateImage(plate.file))
        }
    }

    func testCoverageMatchesGameAndExpressionIDs() throws {
        let url = try XCTUnwrap(GameFiles.url("storybook-petvet", "json", game: "Storybook"))
        let m = try JSONDecoder().decode(PetVetFlatManifest.self, from: Data(contentsOf: url))
        XCTAssertEqual(m.schema, "glimmie.storybook-petvet.v1")
        XCTAssertEqual(m.id, PetVetGame.id)
        XCTAssertEqual(m.validationErrors(), [])
        _ = try flat()
        XCTAssertEqual(m.items.count, 98)
        XCTAssertEqual(m.order, repo.order)
        XCTAssertEqual(m.order.count, 16)
        XCTAssertEqual(m.toolOrder, VetTool.allCases.map(\.rawValue))
        XCTAssertEqual(m.toolOrder.count, 20)
        XCTAssertEqual(repo.props.count, 29)
        XCTAssertEqual(PetVetFind.allCases.count, 8)

        let eyes = ["open", "sparkle", "sad", "tired", "blink", "happy", "wince"]
        let mouths = ["smile", "grin", "frown", "wavy", "ouch", "o", "yum", "wide"]
        var ids = Set(repo.order.map { "patient:" + $0 })
        ids.formUnion(VetTool.allCases.map { "tool:" + $0.rawValue })
        ids.formUnion(repo.props.keys.map { "prop:" + $0 })
        ids.formUnion(PetVetFind.allCases.map { "find:" + $0.rawValue })
        ids.formUnion(eyes.map { "code:eyes_" + $0 })
        ids.formUnion(mouths.map { "code:mouth_" + $0 })
        ids.insert("code:cheeks")
        XCTAssertEqual(Set(m.items.filter { $0.value.coverage }.keys), ids)
    }

    func testEveryPathParsesAndUsesStorybookInk() throws {
        let art = try flat()
        for (id, item) in art.manifest.items {
            XCTAssertFalse(item.parts.isEmpty, id)
            XCTAssertEqual(art.paths(item: id).count, item.parts.count, id)
            XCTAssertEqual(item.anchor.count, 2, id)
            XCTAssertTrue(item.anchor.allSatisfy { (0...1).contains($0) }, id)
            XCTAssertTrue(["fill", "contain"].contains(item.fit), id)
            for rect in [item.repo, item.artRect] {
                XCTAssertEqual(rect.count, 4, id)
                XCTAssertTrue(rect.suffix(2).allSatisfy { $0 > 0 }, id)
            }
            for part in item.parts {
                let path = try XCTUnwrap(StorybookPathParser.path(part.d), id)
                XCTAssertFalse(path.isEmpty, id)
                XCTAssertTrue(part.fill != nil || part.stroke != nil, id)
                for hex in [part.fill, part.stroke].compactMap({ $0 }) {
                    XCTAssertFalse(Color.isNearBlack(storybookHex: hex), "\(id): \(hex)")
                    XCTAssertFalse(["#FF8FB8", "#C9B6FF"].contains(hex.uppercased()), id)
                }
                XCTAssertTrue((0...1).contains(part.opacity ?? 1), id)
                if part.stroke != nil { XCTAssertGreaterThan(part.strokeWidth ?? 0, 0, id) }
            }
        }
    }

    func testPatientGeometryAndBakedFeatureBounds() throws {
        let m = try flat().manifest
        XCTAssertEqual(m.patient, [600, 660])
        XCTAssertEqual(m.room, [1400, 834])
        XCTAssertEqual(VetLayout.k, 0.86)
        XCTAssertEqual(VetLayout.bottomMargin, 50)
        func pair(_ p: CGPoint) -> [Double] { [Double(p.x), Double(p.y)] }
        XCTAssertEqual(m.anchors, VetAnchors.all.mapValues(pair))
        XCTAssertEqual(m.anchors, repo.anchors.mapValues(pair))

        for id in repo.order {
            let animal = try XCTUnwrap(repo.animals[id])
            let item = try XCTUnwrap(m.items["patient:" + id])
            XCTAssertEqual(item.eye, pair(animal.eye), id)
            XCTAssertEqual(item.mouth, pair(animal.mouth), id)
            XCTAssertEqual(item.anchor, [0.5, 1], id)
            let box = item.repo
            XCTAssertEqual(box[0] + box[2] / 2, 300, accuracy: 0.1, id)
            XCTAssertEqual(box[1] + box[3], 640, accuracy: 0.11, id)
            XCTAssertEqual(max(box[2], box[3]), 540, accuracy: 0.1, id)
            let face = try XCTUnwrap(item.face, id)
            XCTAssertEqual(face.eyes.count, 2, id)
            for rect in face.eyes + [face.mouth] {
                XCTAssertEqual(rect.count, 4, id)
                XCTAssertGreaterThan(rect[2], 0, id)
                XCTAssertGreaterThan(rect[3], 0, id)
                XCTAssertGreaterThanOrEqual(rect[0], 0, id)
                XCTAssertGreaterThanOrEqual(rect[1], 0, id)
                XCTAssertLessThanOrEqual(rect[0] + rect[2], 600, id)
                XCTAssertLessThanOrEqual(rect[1] + rect[3], 660, id)
            }
            XCTAssertLessThan(face.eyes[0][0], face.eyes[1][0], id)
            for eye in face.eyes { XCTAssertGreaterThan(face.mouth[1], eye[1], id) }
            for hex in [face.cover, face.rightCover, face.ink, face.mouthCover] {
                XCTAssertEqual(hex.first, "#", id)
                XCTAssertEqual(hex.count, 7, id)
                XCTAssertNotNil(UInt32(hex.dropFirst(), radix: 16), id)
            }
            if id == "panda" { XCTAssertEqual(face.ink.uppercased(), "#FDF8EE") }
        }
    }

    func testToolsPropOriginsAndBadgeRects() throws {
        let m = try flat().manifest
        for tool in VetTool.allCases {
            let id = tool.rawValue
            let item = try XCTUnwrap(m.items["tool:" + id])
            let old = try XCTUnwrap(repo.tools[tool])
            XCTAssertEqual(item.tip, [Double(old.tip.x), Double(old.tip.y)], id)
            XCTAssertEqual(VetArt.color(item.tint), old.tint, id)
        }
        // Asymmetric props (e.g. thorn) still rotate around patient-space (0,0).
        for id in repo.props.keys {
            let r = try XCTUnwrap(m.items["prop:" + id]?.repo)
            XCTAssertLessThan(r[0], 0, id)
            XCTAssertLessThan(r[1], 0, id)
            XCTAssertGreaterThan(r[0] + r[2], 0, id)
            XCTAssertGreaterThan(r[1] + r[3], 0, id)
        }
        XCTAssertEqual(m.items["prop:seat"]?.repo, [-150, -110, 300, 240])
        XCTAssertEqual(m.items["prop:chill"]?.repo, [-194, -82, 388, 112.2])
        XCTAssertEqual(m.items["tool:stethoscope"]?.repo, [33.7, 9, 72.6, 123])
        for find in PetVetFind.allCases {
            let item = try XCTUnwrap(m.items["find:" + find.rawValue])
            XCTAssertEqual(item.repo, [-50, -50, 100, 100])
            XCTAssertEqual(item.fit, "contain")
        }
    }

    func testRoomPlatesAndCornerPairConversion() throws {
        let art = try flat()
        let plates = art.manifest.plates
        XCTAssertEqual(Set(plates.keys), ["exam", "lobby"])
        for (id, plate) in plates {
            XCTAssertEqual(plate.file, "petvet-\(id).png")
            XCTAssertEqual(plate.design, [1400, 834])
            let image = try XCTUnwrap(art.plateImage(plate.file)?.cgImage)
            XCTAssertEqual(image.width, 2800)
            XCTAssertEqual(image.height, 1668)
            XCTAssertNotNil(PetVetFlat.plateImage(id))
        }
        let exam = try XCTUnwrap(plates["exam"])
        let lobby = try XCTUnwrap(plates["lobby"])
        // Source [320,570]–[1080,800] is *not* x/y/width/height.
        XCTAssertEqual(exam.shapes.first { $0.id == "exam_table" }?.rect, [320, 570, 760, 230])
        XCTAssertEqual(lobby.shapes.first { $0.id == "clinic_sign" }?.rect, [600, 60, 200, 200])
        XCTAssertFalse(lobby.shapes.contains { $0.id == "seat" }, "seats scroll with patients")
    }

    func testLiveTableSupportsEveryPatientAcrossStageSizes() throws {
        let art = try flat()
        let stage = CGSize(width: 1024, height: 834)
        let layout = VetLayout(size: stage)
        let table = try XCTUnwrap(art.manifest.items["roomProp:exam_table"])
        let top = try XCTUnwrap(table.parts.first { $0.fill == "#F4EBD9" }?.bbox)
        for size in [stage, CGSize(width: 900, height: 834), CGSize(width: 1366, height: 768)] {
            let screen = GameStageMap(size: size)
            let frame = PetVetFlat.examTableRect(in: size)
            let start = frame.minY + frame.height * CGFloat(top[1] / table.art[1])
            let end = start + frame.height * CGFloat(top[3] / table.art[1])
            XCTAssertEqual(frame.midX, size.width / 2, accuracy: 0.01)
            // Use the actual feet, not just the edge of the transparent canvas.
            for id in repo.order {
                let patient = try XCTUnwrap(art.manifest.items["patient:" + id])
                let bottom = try XCTUnwrap(patient.parts.map { $0.bbox[1] + $0.bbox[3] }.max())
                let y = patient.repoRect.minY + patient.repoRect.height * CGFloat(bottom / patient.art[1])
                let feet = screen.screen(layout.toRoom(CGPoint(x: 300, y: y)))
                XCTAssertTrue((start...end).contains(feet.y), "\(id) at \(size)")
            }
            let shadow = PetVetFlat.examContactShadow
            XCTAssertEqual(shadow.midY, 615)
            for y in [shadow.minY, shadow.maxY] {
                let edge = screen.screen(layout.toRoom(CGPoint(x: 300, y: y)))
                XCTAssertTrue((start...end).contains(edge.y), "contact shadow at \(size)")
            }
        }
    }

    func testColdCuesKeepEyesClearAndExamBlushIsSofter() throws {
        _ = try flat()
        for animal in repo.animals.values {
            let cues = PetVetFlat.chillRects(eyeY: animal.eye.y)
            XCTAssertEqual(cues.count, 2)
            // Allow for the widest eyes, ±6/5 tracking and the brows.
            let eyes = CGRect(x: animal.eye.x - 40, y: animal.eye.y - 52,
                              width: 600 - 2 * animal.eye.x + 80, height: 100)
            for rect in cues {
                XCTAssertFalse(rect.isEmpty)
                XCTAssertFalse(rect.intersects(eyes), animal.id)
            }
        }
        XCTAssertTrue((0.4...0.8).contains(PetVetFlat.blushScale))
        XCTAssertTrue((0.4...0.8).contains(PetVetFlat.blushOpacity))
    }

    func testActionTipsAndFindsUseVisibleForegroundInk() throws {
        let art = try flat()
        // Probe the last painted fill, not merely the presence of a path:
        // the old Super Vet cross was in the SVG but concealed by the heart.
        func fill(_ key: String, at point: CGPoint) throws -> String? {
            let item = try XCTUnwrap(art.manifest.items[key])
            let r = item.repoRect
            let source = CGPoint(
                x: item.artRect[0] + Double((point.x - r.minX) / r.width) * item.artRect[2],
                y: item.artRect[1] + Double((point.y - r.minY) / r.height) * item.artRect[3])
            let paths = art.paths(item: key)
            for i in item.parts.indices.reversed() where paths[i].contains(source) {
                if let color = item.parts[i].fill { return color }
            }
            return nil
        }
        let spoon = try XCTUnwrap(repo.tools[.syrup]?.tip)
        let cream = try XCTUnwrap(repo.tools[.cream]?.tip)
        XCTAssertEqual(spoon, CGPoint(x: 66, y: 76))
        XCTAssertEqual(cream, CGPoint(x: 112, y: 78))
        XCTAssertEqual(try fill("tool:syrup", at: spoon), "#D8C5A3")
        XCTAssertEqual(try fill("tool:cream", at: cream), "#F4EBD9")
        let brush = try XCTUnwrap(repo.tools[.brush]?.tip)
        let toothbrush = try XCTUnwrap(repo.tools[.toothbrush]?.tip)
        XCTAssertEqual(try fill("tool:brush", at: brush), "#F3B397")
        XCTAssertEqual(try fill("tool:toothbrush", at: toothbrush), "#F4EBD9")
        XCTAssertEqual(try fill("find:superVet", at: .zero), "#FDF8EE")
        let bath = try XCTUnwrap(art.manifest.items["find:sparkleBath"])
        XCTAssertTrue(bath.parts.contains { $0.fill == "#66A395" })
        let rim = try XCTUnwrap(bath.parts.first { $0.stroke == "#2E4057" })
        XCTAssertEqual(rim.strokeWidth, 3.5)
        XCTAssertEqual(rim.d.filter { $0 == "M" }.count, 5)
        XCTAssertEqual(try fill("find:superVet", at: CGPoint(x: -12, y: 0)), "#C2655E")
    }

    func testWholeManifestRejectedForInvalidSchemaCoverageOrPlate() throws {
        _ = try flat()
        let url = try XCTUnwrap(GameFiles.url("storybook-petvet", "json", game: "Storybook"))
        typealias Object = [String: Any]
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? Object)
        func reject(_ key: String, _ value: Any) throws {
            var copy = json
            copy[key] = value
            let data = try JSONSerialization.data(withJSONObject: copy)
            let manifest = try JSONDecoder().decode(PetVetFlatManifest.self, from: data)
            XCTAssertNil(PetVetFlatArt(validating: manifest), "invalid \(key) must disable every surface")
        }
        try reject("schema", "unsupported")
        var items = try XCTUnwrap(json["items"] as? Object)
        // Keep the same *count* while substituting an unrelated ID.
        let bandage = try XCTUnwrap(items.removeValue(forKey: "prop:bandage"))
        items["prop:not-a-bandage"] = bandage
        try reject("items", items)
        var withoutSign = try XCTUnwrap(json["items"] as? Object)
        XCTAssertNotNil(withoutSign.removeValue(forKey: "code:heart_cross"))
        try reject("items", withoutSign)
        var plates = try XCTUnwrap(json["plates"] as? Object)
        var lobby = try XCTUnwrap(plates.removeValue(forKey: "lobby") as? Object)
        try reject("plates", plates)
        lobby["file"] = "no-such-petvet-plate.png"
        plates["lobby"] = lobby
        try reject("plates", plates)

        // Valid metadata alone is not enough: simulate a lost file in the bundle.
        let art = try flat()
        for missing in ["petvet-exam.png", "petvet-lobby.png"] {
            var requested: [String] = []
            let incomplete = PetVetFlatArt(validating: art.manifest, loadPlate: { file in
                requested.append(file)
                return file == missing ? nil : art.plateImage(file)
            })
            XCTAssertTrue(requested.contains(missing))
            XCTAssertNil(incomplete, missing)
        }
    }

    @MainActor
    func testUnavailableArtDeclinesEveryDrawCall() throws {
        let animal = try XCTUnwrap(repo.animals["puppy"])
        XCTAssertNil(PetVetFlat.plateImage("exam", art: nil))
        let canvas = Canvas { ctx, _ in
            XCTAssertFalse(PetVetFlat.drawPatient(animal, face: .calm, in: ctx, art: nil))
            XCTAssertFalse(PetVetFlat.drawTool(.bandage, in: ctx, art: nil))
            XCTAssertFalse(PetVetFlat.drawProp("bandage", in: ctx, art: nil))
            XCTAssertFalse(PetVetFlat.drawFind(.firstHeal, in: ctx, art: nil))
            XCTAssertFalse(PetVetFlat.drawRoom("exam", in: ctx, art: nil))
            XCTAssertFalse(PetVetFlat.drawExamTable(in: ctx, size: CGSize(width: 1024, height: 834), art: nil))
            XCTAssertFalse(PetVetFlat.drawChill(eyeY: 270, t: 0, in: ctx, art: nil))
            XCTAssertFalse(PetVetFlat.drawBubbles(at: .zero, scale: 0.5, in: ctx, art: nil))
            let sign = CGRect(x: 0, y: 0, width: 72, height: 72)
            XCTAssertFalse(PetVetFlat.drawClinicMark(in: sign, ctx: ctx, art: nil))
        }
        XCTAssertNotNil(ImageRenderer(content: canvas.frame(width: 10, height: 10)).uiImage)
    }

    func testPreFlatClinicSaveStillDecodes() throws {
        let json = """
        {"healed":{"fox":2},
         "stickers":{"fox":[{"prop":"bow5","x":300,"y":150,"scale":0.8,"rotation":-10}]},
         "visits":{"fox":{"animal":"fox","spots":[
           {"id":0,"ailment":"cold","anchor":"nose"},
           {"id":1,"ailment":"mud","anchor":"headL","stage":1,"progress":0.25}]}}}
        """
        let save = try JSONDecoder().decode(VetClinicSave.self, from: Data(json.utf8))
        XCTAssertEqual(PetVetGame.id, "petvet")
        XCTAssertEqual(PetVetGame.healRewardCoins, 5)
        XCTAssertEqual(save.healed["fox"], 2)
        XCTAssertEqual(save.stickers["fox"], [VetSticker(prop: "bow5", x: 300, y: 150, rotation: -10)])
        let visit = try XCTUnwrap(save.visits["fox"])
        XCTAssertEqual(visit.spots.first, VetSpot(id: 0, ailment: .cold, anchor: "nose"))
        XCTAssertEqual(visit.spots.last?.progress, 0.25)
        XCTAssertEqual(visit.neededTools, [.thermometer, .shower])
        let encoded = try JSONEncoder().encode(save)
        XCTAssertEqual(try JSONDecoder().decode(VetClinicSave.self, from: encoded), save)
    }

    @MainActor
    func testEveryPatientAndFaceRenders() throws {
        _ = try flat()
        let faces: [VetFace] = [.calm, .sad, .poorly, .ouch, .giggle, .yum,
                                .wow, .oh, .brushing, .sneeze, .blinkSmile]
        for id in repo.order {
            let animal = try XCTUnwrap(repo.animals[id])
            let sheet = Canvas { ctx, _ in
                for (i, face) in faces.enumerated() {
                    var c = ctx
                    c.translateBy(x: CGFloat(i * 120), y: 0)
                    c.scaleBy(x: 0.2, y: 0.2)
                    XCTAssertTrue(PetVetFlat.drawPatient(animal, face: face, in: c), id)
                }
            }
            let row = sheet.frame(width: CGFloat(faces.count * 120), height: 132)
            XCTAssertNotNil(ImageRenderer(content: row).uiImage, id)
        }
    }

    @MainActor
    func testLookTrackingBlinkAndHeldToolFace() throws {
        _ = try flat()
        let puppy = try XCTUnwrap(repo.animals["puppy"])
        @MainActor func render(_ face: VetFace, look: CGVector = .zero, exam: Bool = false) throws -> Data {
            let canvas = Canvas { ctx, _ in
                VetPatientPainter.draw(puppy, face: face, look: look, in: ctx, exam: exam)
            }
            let picture = canvas.frame(width: 600, height: 660)
            return try XCTUnwrap(ImageRenderer(content: picture).uiImage?.pngData())
        }
        let offset = CGVector(dx: 6, dy: -5)
        for face in [VetFace.calm, .sad, .wow, VetFace(eyes: "open", mouth: "wavy", brows: true)] {
            XCTAssertNotEqual(try render(face), try render(face, look: offset), face.eyes)
        }
        XCTAssertNotEqual(try render(.calm), try render(.blinkSmile))
        XCTAssertNotEqual(try render(.calm), try render(.calm, exam: true), "softer exam blush")
        let blink = VetFace(eyes: "blink", mouth: "wavy", brows: true)
        XCTAssertEqual(try render(blink), try render(blink, look: offset))
    }

    @MainActor
    func testLobbyExamTileAndAllSmallSurfacesRender() throws {
        _ = try flat()
        var save = VetClinicSave()
        save.visits["puppy"] = VetVisit(animal: "puppy", spots: [
            VetSpot(id: 0, ailment: .mud, anchor: "headR"),
            VetSpot(id: 1, ailment: .cold, anchor: "nose"),
        ])
        save.stickers["puppy"] = [VetSticker(prop: "bow2", x: 190, y: 205, rotation: 12)]
        let clinic = VetClinic(save: save, persist: false)
        let seat = VetSeat(clinic: clinic, animal: "puppy", index: 0, tap: {})
        XCTAssertNotNil(ImageRenderer(content: seat.frame(width: 250, height: 420)).uiImage)
        let exam = VetExamView(clinic: clinic, animal: "puppy", onExit: {}, onBack: {})
        XCTAssertNotNil(ImageRenderer(content: exam.frame(width: 1024, height: 834)).uiImage)
        let tile = PetVetGame.entry.icon().frame(width: 280, height: 280)
        XCTAssertNotNil(ImageRenderer(content: tile).uiImage)
        let cues = Canvas { ctx, _ in
            XCTAssertTrue(PetVetFlat.drawChill(eyeY: 270, t: 0, in: ctx))
            XCTAssertTrue(PetVetFlat.drawBubbles(at: CGPoint(x: 330, y: 346), scale: 0.52, in: ctx))
        }
        XCTAssertNotNil(ImageRenderer(content: cues.frame(width: 600, height: 400)).uiImage)
        for room in ["exam", "lobby"] {
            let plate = Canvas { ctx, size in VetDraw.room(room, size: size, in: ctx) }
            XCTAssertNotNil(ImageRenderer(content: plate.frame(width: 512, height: 417)).uiImage, room)
        }
        for tool in VetTool.allCases {
            let picture = VetToolPicture(tool: tool).frame(width: 176, height: 176)
            XCTAssertNotNil(ImageRenderer(content: picture).uiImage, tool.rawValue)
        }
        for name in repo.props.keys {
            let picture = VetPropPicture(prop: name, units: 400).frame(width: 120, height: 120)
            XCTAssertNotNil(ImageRenderer(content: picture).uiImage, name)
        }
        for find in PetVetFind.allCases {
            let badge = Canvas { ctx, _ in
                ctx.translateBy(x: 50, y: 50)
                find.drawSticker(ctx)
            }
            XCTAssertNotNil(ImageRenderer(content: badge.frame(width: 100, height: 100)).uiImage,
                            find.rawValue)
        }
    }

    @MainActor
    func testTreasureOwnershipChangesEachAffectedRender() throws {
        _ = try flat()
        Coins.shared.resetForTests(balance: 60)
        defer { Coins.shared.resetForTests() }
        @MainActor func pixels<V: View>(_ view: V) throws -> Data {
            let picture = view.frame(width: 176, height: 176)
            return try XCTUnwrap(ImageRenderer(content: picture).uiImage?.pngData())
        }
        @MainActor func wrap() throws -> Data {
            try pixels(Canvas { ctx, _ in
                VetFX.drawWrap(ctx, at: CGPoint(x: 88, y: 88), started: nil, t: 10)
            })
        }
        let plainScope = try pixels(VetToolPicture(tool: .stethoscope))
        let plainTool = try pixels(VetToolPicture(tool: .bandage))
        let plainProp = try pixels(VetPropPicture(prop: "bandage"))
        let plainWrap = try wrap()
        XCTAssertTrue(Coins.shared.buy("petvet/heartScope", price: 10))
        XCTAssertNotEqual(plainScope, try pixels(VetToolPicture(tool: .stethoscope)))
        XCTAssertTrue(Coins.shared.buy("petvet/bowBandage", price: 8))
        XCTAssertNotEqual(plainTool, try pixels(VetToolPicture(tool: .bandage)))
        XCTAssertNotEqual(plainProp, try pixels(VetPropPicture(prop: "bandage")))
        XCTAssertNotEqual(plainWrap, try wrap())
    }
}

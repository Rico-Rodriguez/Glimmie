import XCTest
import SwiftUI
@testable import Glimmie

final class SpriteAtlasTests: XCTestCase {
    private func assertImage1200(_ atlas: SpriteAtlas, _ path: String, _ context: String) throws {
        let img = try XCTUnwrap(atlas.image(path), "\(context): missing image \(path)")
        let cg = try XCTUnwrap(img.cgImage, "\(context): missing cgImage \(path)")
        XCTAssertEqual(cg.width, 1200, "\(context): \(path) width")
        XCTAssertEqual(cg.height, 1200, "\(context): \(path) height")
    }

    func testAllThreeAtlasesLoadAndDecode() {
        XCTAssertEqual(Set(SpriteAtlas.petVet.spritesByID.keys), ["puppy", "kitty", "bunny", "fox"])
        XCTAssertEqual(Set(SpriteAtlas.bakery.spritesByID.keys), Set(BakeryPalette.customers.map { "cust_\($0)" }))
        XCTAssertEqual(Set(SpriteAtlas.dressUp.spritesByID.keys), ["pet_kitty", "pet_puppy", "pet_bunny", "pet_unicorn",
                                                                     "doll-body", "doll-head", "doll-hair-back", "doll-hair-front",
                                                                     "doll-eyes", "doll-brows", "doll-mouth", "doll-cheeks", "doll-nose"])
    }

    func testEveryPetVetAndDressUpLayerExpressionAndEyeSplitLoads() throws {
        let cases: [(String, SpriteAtlas, [String])] = [
            ("PetVet", SpriteAtlas.petVet, ["puppy", "kitty", "bunny", "fox"]),
            ("DressUp", SpriteAtlas.dressUp, ["pet_kitty", "pet_puppy", "pet_bunny", "pet_unicorn"]),
        ]
        for (game, atlas, ids) in cases {
            for id in ids {
                let sp = try XCTUnwrap(atlas.sprite(id), "\(game)/\(id)")
                XCTAssertFalse(sp.faceMergedInHead, "\(game)/\(id) should have separated head & face")

                let roles = Set(sp.layers.map(\.role))
                for req in ["back", "torso", "limbs", "head", "face"] {
                    XCTAssertTrue(roles.contains(req), "\(game)/\(id) missing role \(req)")
                }
                let torso = try XCTUnwrap(sp.layer(role: "torso"))
                let limbs = try XCTUnwrap(sp.layer(role: "limbs"))
                XCTAssertLessThan(torso.zIndex, limbs.zIndex, "\(game)/\(id) torso must render beneath limbs")

                for layer in sp.layers {
                    try assertImage1200(atlas, layer.image, "\(game)/\(id)/layer/\(layer.role)")
                }
                for (ek, expr) in sp.expressions {
                    try assertImage1200(atlas, expr.image, "\(game)/\(id)/expr/\(ek)")
                }

                let split = try XCTUnwrap(sp.eyeTrackSplit, "\(game)/\(id) missing eyeTrackSplit")
                try assertImage1200(atlas, split.eyes, "\(game)/\(id)/eyeSplit.eyes")
                try assertImage1200(atlas, split.rest, "\(game)/\(id)/eyeSplit.rest")

                let rect = atlas.petDrawRect(for: sp)
                XCTAssertTrue(rect.origin.x.isFinite && rect.origin.y.isFinite)
                XCTAssertGreaterThan(rect.width, 0)
                XCTAssertGreaterThan(rect.height, 0)
            }
        }
    }

    func testDollRigsLoadWithLayersAndExpressions() throws {
        let atlas = SpriteAtlas.dressUp
        let expectedRoles: [String: String] = [
            "doll-body": "skin",
            "doll-head": "skin",
            "doll-hair-back": "hair",
            "doll-hair-front": "hair",
            "doll-eyes": "eyes",
            "doll-brows": "hair",
            "doll-mouth": "mouth",
            "doll-cheeks": "cheeks",
            "doll-nose": "skin",
        ]
        for (id, role) in expectedRoles {
            let sp = try XCTUnwrap(atlas.sprite(id), id)
            try assertImage1200(atlas, sp.image, "\(id)/base")
            XCTAssertEqual(sp.layers.count, 1, id)
            let layer = try XCTUnwrap(sp.layer(role: role), "\(id)/role:\(role)")
            XCTAssertTrue(layer.bounds.w > 0 && layer.bounds.h > 0, "\(id) bounds")
            try assertImage1200(atlas, layer.image, "\(id)/layer/\(role)")
            for (ek, expr) in sp.expressions {
                try assertImage1200(atlas, expr.image, "\(id)/expr/\(ek)")
            }
        }
        let eyes = try XCTUnwrap(atlas.sprite("doll-eyes"), "doll-eyes")
        XCTAssertNotNil(eyes.expressions["normal"], "doll-eyes normal")
        XCTAssertNotNil(eyes.expressions["blink"], "doll-eyes blink")
        XCTAssertNotNil(eyes.expressions["happy"], "doll-eyes happy")
        let mouth = try XCTUnwrap(atlas.sprite("doll-mouth"), "doll-mouth")
        XCTAssertNotNil(mouth.expressions["happy"], "doll-mouth happy")
    }

    func testBakeryPartsLoadForEveryCustomer() throws {
        let atlas = SpriteAtlas.bakery
        for name in BakeryPalette.customers {
            let id = "cust_\(name)"
            let sp = try XCTUnwrap(atlas.sprite(id), id)
            let parts = try XCTUnwrap(sp.bakeryParts, "\(id) missing bakeryParts")
            try assertImage1200(atlas, parts.base, "\(id)/base")
            for k in ["open", "blink", "happy", "star"] {
                let path = try XCTUnwrap(parts.eyes[k], "\(id)/eyes.\(k)")
                try assertImage1200(atlas, path, "\(id)/eyes.\(k)")
            }
            for k in ["smile", "open", "chew"] {
                let path = try XCTUnwrap(parts.mouths[k], "\(id)/mouths.\(k)")
                try assertImage1200(atlas, path, "\(id)/mouths.\(k)")
            }
            let rect = atlas.bakeryDrawRect(for: sp)
            XCTAssertTrue(rect.origin.x.isFinite && rect.origin.y.isFinite)
            XCTAssertGreaterThan(rect.width, 0)
            XCTAssertGreaterThan(rect.height, 0)
        }
    }

    @MainActor
    func testSharedCustomerRendererAnimatesTheNewCustomers() throws {
        for name in ["panda", "fox", "piggy", "frog"] {
            let idle = ImageRenderer(content: BakeryCustomerSprite(name: name).frame(width: 200, height: 220))
            let chewing = ImageRenderer(content: BakeryCustomerSprite(
                name: name, eyes: "happy", mouth: "chew"
            ).frame(width: 200, height: 220))
            XCTAssertNotEqual(
                try XCTUnwrap(idle.uiImage?.pngData()),
                try XCTUnwrap(chewing.uiImage?.pngData()),
                name
            )
        }
    }

    func testFaceAndPoseExpressionMappings() throws {
        XCTAssertEqual(VetPatientPainter.spriteExpressionKey(for: .calm), "calm")
        XCTAssertEqual(VetPatientPainter.spriteExpressionKey(for: .blinkSmile), "blink")
        XCTAssertEqual(VetPatientPainter.spriteExpressionKey(for: .giggle), "happy")
        XCTAssertEqual(VetPatientPainter.spriteExpressionKey(for: .yum), "yum")
        XCTAssertEqual(VetPatientPainter.spriteExpressionKey(for: .wow), "sparkle")
        XCTAssertEqual(VetPatientPainter.spriteExpressionKey(for: .sad), "sad")
        XCTAssertEqual(VetPatientPainter.spriteExpressionKey(for: .poorly), "sad")
        XCTAssertEqual(VetPatientPainter.spriteExpressionKey(for: .ouch), "ouch")
        XCTAssertEqual(VetPatientPainter.spriteExpressionKey(for: .sneeze), "ouch")
        XCTAssertEqual(VetPatientPainter.spriteExpressionKey(for: .oh), "open_mouth")
        XCTAssertEqual(VetPatientPainter.spriteExpressionKey(for: .brushing), "open_mouth")

        let kitty = try XCTUnwrap(SpriteAtlas.dressUp.sprite("pet_kitty"))
        let unicorn = try XCTUnwrap(SpriteAtlas.dressUp.sprite("pet_unicorn"))

        XCTAssertEqual(PetPainter.spriteExpressionKey(for: .still, sprite: kitty), "calm")
        XCTAssertEqual(PetPainter.spriteExpressionKey(for: PetPose(eyes: "blink", mouth: "smile"), sprite: kitty), "blink")
        XCTAssertEqual(PetPainter.spriteExpressionKey(for: PetPose(eyes: "happy", mouth: "grin"), sprite: kitty), "happy")
        XCTAssertEqual(PetPainter.spriteExpressionKey(for: PetPose(eyes: "sparkle", mouth: "grin"), sprite: kitty), "sparkle")
        XCTAssertEqual(PetPainter.spriteExpressionKey(for: PetPose(eyes: "tired", mouth: "smile"), sprite: kitty), "sad")
        XCTAssertEqual(PetPainter.spriteExpressionKey(for: PetPose(eyes: "tired", mouth: "smile"), sprite: unicorn), "sleepy")
        XCTAssertEqual(PetPainter.spriteExpressionKey(for: PetPose(eyes: "happy", mouth: "yum"), sprite: kitty), "yum")
        XCTAssertEqual(PetPainter.spriteExpressionKey(for: PetPose(eyes: "open", mouth: "wide"), sprite: kitty), "open_mouth")
        XCTAssertEqual(PetPainter.spriteExpressionKey(for: PetPose(eyes: "open", mouth: "o"), sprite: kitty), "open_mouth")
    }

    @MainActor
    func testPetVetUnicornRendersTheSharedRigWithDifferentExpressions() throws {
        let (atlas, unicorn) = try XCTUnwrap(VetPatientPainter.rig(for: "unicorn"))
        XCTAssertTrue(atlas === SpriteAtlas.dressUp)
        XCTAssertEqual(unicorn.id, "pet_unicorn")
        XCTAssertNil(VetPatientPainter.rig(for: "duckling"))

        let calm = ImageRenderer(content: VetPatientPicture(animal: "unicorn").frame(width: 240, height: 264))
        let happy = ImageRenderer(content: VetPatientPicture(animal: "unicorn", face: .giggle).frame(width: 240, height: 264))
        let calmPNG = try XCTUnwrap(calm.uiImage?.pngData())
        let happyPNG = try XCTUnwrap(happy.uiImage?.pngData())
        XCTAssertNotEqual(calmPNG, happyPNG)
    }

    @MainActor
    func testDressUpFoxRendersTheSharedRigWithFurDye() throws {
        let (atlas, fox) = try XCTUnwrap(PetPainter.rig(for: "fox"))
        XCTAssertTrue(atlas === SpriteAtlas.petVet)
        XCTAssertEqual(fox.id, "fox")

        let original = PetLook(kind: "fox")
        var dyed = original
        dyed.dye = 5
        let plain = ImageRenderer(content: PetThumb(pet: original).frame(width: 240, height: 264))
        let colored = ImageRenderer(content: PetThumb(pet: dyed).frame(width: 240, height: 264))
        let plainPNG = try XCTUnwrap(plain.uiImage?.pngData())
        let coloredPNG = try XCTUnwrap(colored.uiImage?.pngData())
        XCTAssertNotEqual(plainPNG, coloredPNG)
    }

    @MainActor
    func testSpaToyRigsLoadAndTurtleKeepsPaddling() throws {
        let atlas = SpriteAtlas.spa
        XCTAssertEqual(Set(atlas.spritesByID.keys), ["duck", "golden-duck", "whale", "turtle"])
        for sprite in atlas.spritesByID.values {
            XCTAssertGreaterThan(sprite.layers.count, 1, sprite.id)
            try assertImage1200(atlas, sprite.image, sprite.id)
            for layer in sprite.layers {
                try assertImage1200(atlas, layer.image, layer.id)
            }
        }
        let turtle = try XCTUnwrap(atlas.sprite("turtle"))
        XCTAssertNotNil(turtle.layer(role: "flippers"))

        func frame(at time: Double) throws -> Data {
            let canvas = Canvas { ctx, size in
                var toy = ctx
                toy.translateBy(x: size.width / 2, y: size.height / 2)
                ThingPainter.turtle(toy, t: time)
            }
            let renderer = ImageRenderer(content: canvas.frame(width: 140, height: 90))
            return try XCTUnwrap(renderer.uiImage?.pngData())
        }
        XCTAssertNotEqual(try frame(at: 0), try frame(at: .pi / 10))
    }

    @MainActor
    func testTidyCharacterRigsKeepTheExistingColorAndExpressionChoices() throws {
        let atlas = SpriteAtlas.tidy
        let expected: Set<String> = [
            "hanbok-bear", "teddy", "star", "hanbok-doll", "piggy-bank", "plush-bunny", "plush-cat",
            "portrait", "bunny-slippers", "succulent-pot", "rice-cooker", "daisy-portrait",
        ]
        XCTAssertEqual(Set(atlas.spritesByID.keys), expected)
        for id in expected {
            let sprite = try XCTUnwrap(atlas.sprite(id), id)
            try assertImage1200(atlas, sprite.image, id)
            XCTAssertGreaterThan(sprite.layers.count, 1, id)
            for layer in sprite.layers {
                try assertImage1200(atlas, layer.image, layer.id)
            }
            for expression in sprite.expressions.values {
                try assertImage1200(atlas, expression.image, id)
            }
        }
        for id in ["hanbok-bear", "plush-cat"] {
            let sprite = try XCTUnwrap(atlas.sprite(id))
            XCTAssertNotNil(sprite.layer(role: "face"), id)
            XCTAssertNotNil(sprite.expressions["happy"], id)
        }
        let interactiveLayers: [String: Set<String>] = [
            "hanbok-bear": ["left-arm", "right-arm"],
            "teddy": ["bow"],
            "star": ["body"],
            "hanbok-doll": ["skirt"],
            "plush-bunny": ["left-ear", "right-ear", "bow"],
            "plush-cat": ["tail"],
            "bunny-slippers": ["fabric"],
            "succulent-pot": ["pot"],
            "rice-cooker": ["body"],
        ]
        for (id, required) in interactiveLayers {
            let sprite = try XCTUnwrap(atlas.sprite(id), id)
            XCTAssertTrue(Set(sprite.layers.map(\.role)).isSuperset(of: required), id)
        }

        func render(_ draw: @escaping (GraphicsContext) -> Void) throws -> Data {
            let canvas = Canvas { context, size in
                var centered = context
                centered.translateBy(x: size.width / 2, y: size.height / 2)
                draw(centered)
            }
            let renderer = ImageRenderer(content: canvas.frame(width: 240, height: 260))
            return try XCTUnwrap(renderer.uiImage?.pngData())
        }

        let purpleBow = try render { TidyArt.draw(.teddy, color: 6, in: $0) }
        let pinkBow = try render { TidyArt.draw(.teddy, color: 7, in: $0) }
        XCTAssertNotEqual(purpleBow, pinkBow)
        let stillCat = try render { UnpackingItemArt.draw(.plushCat, color: 7, in: $0) }
        let pettedCat = try render { UnpackingItemArt.draw(.plushCat, color: 7, in: $0, interactPhase: 0.5) }
        XCTAssertNotEqual(stillCat, pettedCat)
    }

    @MainActor
    func testSalonIllustrationsLoadAndKeepTheToolsInteractive() throws {
        let atlas = SpriteAtlas.salon
        let room = ["wallpaper", "wainscot", "floor", "vanity-mirror", "counter-ledge", "bottles-left",
                    "bottles-right", "pendant", "chair-front", "chair-back", "chair-base", "cape"]
        let client = ["client-skin", "hair-texture"]
        let tools = ["tool-comb", "tool-shampoo", "tool-shower", "tool-towel", "tool-dryer", "tool-star-dryer",
                     "tool-curler", "tool-straightener", "tool-glitter", "tool-grow", "tool-scissor-half", "tool-dye"]
        let clips = HairClip.Kind.allCases.map { "clip-\($0.rawValue)" } + ["clip-scrunchie"]
        XCTAssertEqual(Set(atlas.spritesByID.keys), Set(room + client + tools + clips))
        for sprite in atlas.spritesByID.values {
            try assertImage1200(atlas, sprite.image, sprite.id)
            XCTAssertFalse(sprite.layers.isEmpty, sprite.id)
            for part in sprite.layers {
                try assertImage1200(atlas, part.image, part.id)
            }
        }
        XCTAssertNotNil(atlas.sprite("cape")?.layer(role: "fabric"))
        XCTAssertNotNil(atlas.sprite("tool-dye")?.layer(role: "bristles"))

        func render(_ tool: SalonTool, dye: RGB, open: CGFloat = 0) throws -> Data {
            let canvas = Canvas { context, _ in
                SalonToolArt.draw(tool, dye: dye, open: open, in: context)
            }
            let renderer = ImageRenderer(content: canvas.frame(width: 108, height: 108))
            return try XCTUnwrap(renderer.uiImage?.pngData())
        }
        let pink = RGB(1, 0.5, 0.75)
        XCTAssertNotEqual(try render(.scissors, dye: pink), try render(.scissors, dye: pink, open: 0.8))
        XCTAssertNotEqual(try render(.dye, dye: pink), try render(.dye, dye: RGB(0.35, 0.7, 1)))
    }

    @MainActor
    func testColoringRigsLoadAndRenderWithVectorFallback() throws {
        let atlas = SpriteAtlas.coloring
        let stickers = ColoringVectorSticker.allCases.map { "sticker-\($0.rawValue)" }
        let tools = ["tool-crayon", "tool-eraser", "tool-fill", "tool-glitter", "tool-marker",
                     "tool-paint", "tool-pencil", "tool-rainbow", "tool-stamps", "tool-stamps-heart",
                     "tool-stamps-sparkle", "tool-stamps-star", "tool-stickers"]
        // Eight stickers are still pending NB3 regeneration (their NB2.1 sources
        // have opaque white backgrounds): they are absent from the atlas and
        // render via the vector fallback. Expect 31 rigs until they land.
        let pendingNB3 = ["sticker-star", "sticker-iceCream", "sticker-lollipop", "sticker-magicWand",
                          "sticker-moon", "sticker-musicNote", "sticker-paw", "sticker-puppy"]
        XCTAssertEqual(Set(atlas.spritesByID.keys),
                       Set((stickers + tools).filter { !pendingNB3.contains($0) }))
        for sprite in atlas.spritesByID.values {
            try assertImage1200(atlas, sprite.image, sprite.id)
            XCTAssertFalse(sprite.layers.isEmpty, sprite.id)
            for part in sprite.layers {
                try assertImage1200(atlas, part.image, part.id)
            }
        }

        func renderSticker(_ sticker: ColoringVectorSticker) throws -> Data {
            let canvas = Canvas { context, size in
                ColoringVectorStickers.draw(sticker, in: context, size: size)
            }
            let renderer = ImageRenderer(content: canvas.frame(width: 108, height: 108))
            return try XCTUnwrap(renderer.uiImage?.pngData())
        }
        XCTAssertFalse(try renderSticker(.balloon).isEmpty)
        XCTAssertNotEqual(try renderSticker(.balloon), try renderSticker(.heart))
        // A pending sticker still draws through the vector fallback.
        XCTAssertFalse(try renderSticker(.star).isEmpty)
        XCTAssertNotEqual(try renderSticker(.star), try renderSticker(.balloon))

        func renderTool(_ tool: ColoringTool) throws -> Data {
            let view = ColoringToolIcon(tool: tool, color: PaintColor(r: 1, g: 0.5, b: 0.75))
            let renderer = ImageRenderer(content: view.frame(width: 108, height: 108))
            return try XCTUnwrap(renderer.uiImage?.pngData())
        }
        XCTAssertFalse(try renderTool(.crayon).isEmpty)
        XCTAssertNotEqual(try renderTool(.crayon), try renderTool(.pencil))
    }

    @MainActor
    func testPotionLabRigsRenderExpressionsAndKeepTheirLayersAligned() throws {
        let atlas = SpriteAtlas.potionLab
        XCTAssertEqual(Set(atlas.spritesByID.keys), ["dragon", "frog"])
        for kind in [LabCreature.dragon, .frog] {
            let sprite = try XCTUnwrap(atlas.sprite(kind.rawValue))
            XCTAssertEqual(sprite.sortedLayers.last?.role, "face")
            let split = try XCTUnwrap(sprite.eyeTrackSplit)
            XCTAssertEqual(split.centers?.count, 2)
            try assertImage1200(atlas, split.eyes, kind.rawValue)
            try assertImage1200(atlas, split.rest, kind.rawValue)
            try assertImage1200(atlas, sprite.image, kind.rawValue)
            for layer in sprite.layers {
                try assertImage1200(atlas, layer.image, layer.id)
            }
            for key in ["calm", "blink", "happy", "sparkle", "open_mouth", "ouch"] {
                let expression = try XCTUnwrap(sprite.expressions[key])
                try assertImage1200(atlas, expression.image, key)
            }
            let calm = ImageRenderer(content: PetThumb(pet: kind.petLook, preferredAtlas: atlas).frame(width: 240, height: 264))
            let happy = ImageRenderer(content: PetThumb(
                pet: kind.petLook, pose: PetPose(eyes: "happy", mouth: "grin"), preferredAtlas: atlas
            ).frame(width: 240, height: 264))
            let calmPNG = try XCTUnwrap(calm.uiImage?.pngData())
            let happyPNG = try XCTUnwrap(happy.uiImage?.pngData())
            XCTAssertNotEqual(calmPNG, happyPNG)
        }
    }
}

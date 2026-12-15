import SwiftUI
import XCTest
@testable import Glimmie

/// Shared Sunlit Storybook character system: manifest, M/C/Z path parser,
/// paint order, expression visibility, tint binding, blink/sway transforms.
final class StorybookCharacterTests: XCTestCase {

    private func girl() throws -> StorybookManifest {
        try XCTUnwrap(StorybookManifestLoader.girl,
                      "bundled storybook-girl.json must load and validate")
    }

    // MARK: Parser

    func testParserHandlesVtracerAbsoluteAndRelativeCurves() throws {
        let path = try XCTUnwrap(StorybookPathParser.path(
            "M10,10C20,10,30,20,30,30c5,5,5,10,0,15Z"))
        let box = path.boundingRect
        XCTAssertEqual(box.minX, 10, accuracy: 0.001)
        XCTAssertEqual(box.maxY, 45, accuracy: 0.001)
    }

    func testParserHandlesLinesAndImplicitLineto() throws {
        let path = try XCTUnwrap(StorybookPathParser.path("M0,0 40,0H40V30l-40,0Z"))
        XCTAssertEqual(path.boundingRect, CGRect(x: 0, y: 0, width: 40, height: 30))
    }

    func testParserRejectsUnsupportedCommands() {
        XCTAssertNil(StorybookPathParser.path("M10,10A5,5,0,0,1,20,20"))
        XCTAssertNil(StorybookPathParser.path("C1,2,3,4,5,6"))
        XCTAssertNil(StorybookPathParser.path(""))
    }

    func testParserHandlesQuadraticCurves() throws {
        let absPath = try XCTUnwrap(StorybookPathParser.path("M0,0Q20,40,40,0"))
        XCTAssertFalse(absPath.isEmpty)
        let box = absPath.boundingRect
        XCTAssertEqual(box.minX, 0, accuracy: 0.05)
        XCTAssertEqual(box.maxX, 40, accuracy: 0.05)
        XCTAssertEqual(box.minY, 0, accuracy: 0.05)
        XCTAssertEqual(box.maxY, 20, accuracy: 0.05)

        let chainedAndRel = try XCTUnwrap(StorybookPathParser.path("M0,10Q10,0 20,10 30,20 40,10q10,-10 20,0Z"))
        let chainedBox = chainedAndRel.boundingRect
        XCTAssertEqual(chainedBox.minX, 0, accuracy: 0.05)
        XCTAssertEqual(chainedBox.maxX, 60, accuracy: 0.05)
        XCTAssertNil(StorybookPathParser.path("M0,0Q10,20"))
    }

    func testCachedTraceIsIndependentOfDrawingMutations() throws {
        let d = "M+1.5e1,-.5\r\nl5,1.0E+1H15Z"
        var first = try XCTUnwrap(StorybookPathParser.path(d))
        let original = first.boundingRect
        XCTAssertEqual(original, CGRect(x: 15, y: -0.5, width: 5, height: 10))
        first.addRect(CGRect(x: 0, y: 0, width: 500, height: 500))
        let second = try XCTUnwrap(StorybookPathParser.path(d))
        XCTAssertEqual(second.boundingRect, original)
        XCTAssertNil(StorybookPathParser.path("M1,2L4,3e+"))
        XCTAssertNil(StorybookPathParser.path("M1,2L3e+,4"))
        XCTAssertNil(StorybookPathParser.path("M1,2L1e999,4"))
        XCTAssertNil(StorybookPathParser.path("M1,2?"))
    }

    // MARK: Manifest

    func testBundledGirlManifestLoadsValidatesAndCounts() throws {
        let manifest = try girl()
        XCTAssertEqual(manifest.schema, StorybookManifest.schemaID)
        XCTAssertEqual(manifest.parts.count, 38)
        XCTAssertEqual(manifest.expressions, ["neutral", "closed", "laugh", "surprised"])
        XCTAssertEqual(manifest.validationErrors(), [])
        XCTAssertNil(manifest.part("bg"), "cream background path is dropped")
        XCTAssertEqual(manifest.visibleParts(expression: "neutral").count, 19)
    }

    func testPaintOrderIsAuthoredAndNonContiguous() throws {
        let manifest = try girl()
        let ids = manifest.visibleParts(expression: "neutral").map(\.id)
        XCTAssertEqual(Array(ids.prefix(4)),
                       ["hair-back", "face", "dress-main", "hair-top"])
        XCTAssertEqual(manifest.parts.map(\.paintOrder), Array(0..<38))
    }

    func testExpressionVisibilitySwapsFeaturesOnSameBody() throws {
        let manifest = try girl()
        let laugh = manifest.visibleParts(expression: "laugh").map(\.id)
        XCTAssertFalse(laugh.contains("eye-l"))
        XCTAssertFalse(laugh.contains("mouth"))
        XCTAssertTrue(laugh.contains("laugh-1"))
        XCTAssertTrue(laugh.contains("dress-main"), "body never changes")

        let closed = manifest.visibleParts(expression: "closed").map(\.id)
        XCTAssertFalse(closed.contains("eye-l"))
        XCTAssertTrue(closed.contains("mouth"), "mouth stays when eyes close")
        XCTAssertTrue(closed.contains("closed-1"))
    }

    func testHiddenPartIDsAndAnchorsAndClips() throws {
        let manifest = try girl()
        let hidden = manifest.visibleParts(expression: "neutral",
                                           hiddenPartIDs: ["hair-top"]).map(\.id)
        XCTAssertFalse(hidden.contains("hair-top"))

        let hair = try XCTUnwrap(manifest.part("hair-back"))
        XCTAssertEqual(hair.anchorPoint, CGPoint(x: 512, y: 190))
        XCTAssertEqual(hair.clip, [180, 60, 664, 520],
                       "stacked hair silhouette keeps its clip region")
        let eye = try XCTUnwrap(manifest.part("eye-l"))
        XCTAssertEqual(eye.anchorPoint.x, 431.8, accuracy: 0.1)
    }

    func testNoNearBlackFillsAndStoryNavyPasses() throws {
        let manifest = try girl()
        for part in manifest.parts {
            XCTAssertFalse(Color.isNearBlack(storybookHex: part.fill), part.id)
        }
        XCTAssertFalse(Color.isNearBlack(storybookHex: "#2E4057"))
        XCTAssertTrue(Color.isNearBlack(storybookHex: "#0A0A0A"))
    }

    // MARK: Tint + transforms

    func testTintBindingOverridesTracedFillOnlyForTintRoles() throws {
        let manifest = try girl()
        let dress = try XCTUnwrap(manifest.part("dress-main"))
        let sleeve = try XCTUnwrap(manifest.part("sleeve-l"))
        let face = try XCTUnwrap(manifest.part("face"))
        let tints: [String: Color] = ["dress": Theme.sky, "dressShade": Theme.skyShade]
        XCTAssertEqual(manifest.fillColor(for: dress, tints: tints), Theme.sky)
        XCTAssertEqual(manifest.fillColor(for: sleeve, tints: tints), Theme.skyShade)
        XCTAssertEqual(manifest.fillColor(for: face, tints: tints),
                       Color(storybookHex: face.fill))
        XCTAssertEqual(manifest.fillColor(for: dress, tints: [:]),
                       Color(storybookHex: "#CB6E6F"))
    }

    func testBlinkScaleYSquashesEyeAboutItsAnchor() throws {
        let manifest = try girl()
        let eye = try XCTUnwrap(manifest.part("eye-l"))
        let open = try XCTUnwrap(StorybookPathParser.partPath(eye)).boundingRect
        let blink = try XCTUnwrap(
            StorybookPathParser.partPath(eye, blinkScaleY: 0.08)).boundingRect
        XCTAssertEqual(blink.height, open.height * 0.08, accuracy: 0.5)
        XCTAssertEqual(blink.midY, eye.anchorPoint.y, accuracy: 1.0,
                       "blink pivots on the eye anchor, not the origin")
        XCTAssertEqual(blink.width, open.width, accuracy: 0.5)
    }

    func testSwayRotatesHairAboutItsAnchor() throws {
        let manifest = try girl()
        let hair = try XCTUnwrap(manifest.part("hair-top"))
        let still = try XCTUnwrap(StorybookPathParser.partPath(hair)).boundingRect
        let swayed = try XCTUnwrap(
            StorybookPathParser.partPath(hair, swayDegrees: 2.4)).boundingRect
        XCTAssertNotEqual(swayed, still)
        // Rotation about (512, 190): the top edge stays near the anchor line.
        XCTAssertEqual(swayed.minY, still.minY, accuracy: 12)
    }

    func testExpressionCorrectionTransformApplies() throws {
        let manifest = try girl()
        let closedEye = try XCTUnwrap(manifest.part("closed-1"))
        XCTAssertNotNil(closedEye.transform)
        let box = try XCTUnwrap(StorybookPathParser.partPath(closedEye)).boundingRect
        XCTAssertEqual(box.minX, 396.4, accuracy: 1.5)
        XCTAssertEqual(box.minY, 382, accuracy: 1.5)
    }

    func testPartShapeMapsViewBoxIntoRect() throws {
        let manifest = try girl()
        let dress = try XCTUnwrap(manifest.part("dress-main"))
        let shape = StorybookPartShape(part: dress, viewBox: manifest.viewBoxRect)
        let box = shape.path(in: CGRect(x: 0, y: 0, width: 512, height: 512)).boundingRect
        XCTAssertEqual(box.minX, 357.3 / 2, accuracy: 1)
        XCTAssertEqual(box.minY, 532 / 2, accuracy: 1)
        XCTAssertNil(shape.clipRect(in: CGRect(x: 0, y: 0, width: 512, height: 512)))
        let hair = try XCTUnwrap(manifest.part("hair-back"))
        let hairShape = StorybookPartShape(part: hair, viewBox: manifest.viewBoxRect)
        XCTAssertEqual(
            hairShape.clipRect(in: CGRect(x: 0, y: 0, width: 1024, height: 1024)),
            CGRect(x: 180, y: 60, width: 664, height: 520))
    }
}

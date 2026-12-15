import CoreGraphics
import UIKit
import XCTest
@testable import Glimmie

final class HomeVillageArtTests: XCTestCase {
    func testAllBackdropsCottagesMascotPosesTabsAndSoundsLoadCleanly() throws {
        for lane in HomeNeighborhood.allCases {
            let bg = try XCTUnwrap(HomeRasterArt.backdropImage(lane), "Missing bg-\(lane.rawValue)")
            let bgCG = try XCTUnwrap(bg.cgImage)
            XCTAssertGreaterThanOrEqual(bgCG.width, 2048, lane.rawValue)
            XCTAssertGreaterThanOrEqual(bgCG.height, 1536, lane.rawValue)

            let tab = try XCTUnwrap(HomeRasterArt.tabEmblemImage(lane), "Missing tab-\(lane.rawValue)")
            let tabCG = try XCTUnwrap(tab.cgImage)
            XCTAssertGreaterThanOrEqual(tabCG.width, 256, lane.rawValue)
            XCTAssertGreaterThanOrEqual(tabCG.height, 256, lane.rawValue)
            try assertCleanTransparentRGBA(tabCG, requireBottomSeated: false, label: "tab-\(lane.rawValue)")
        }

        for roomID in HomeNeighborhood.allOrderedRoomIDs {
            let cottage = try XCTUnwrap(HomeRasterArt.cottageImage(roomID), "Missing cottage-\(roomID)")
            let cg = try XCTUnwrap(cottage.cgImage)
            XCTAssertGreaterThanOrEqual(cg.width, 512, roomID)
            XCTAssertGreaterThanOrEqual(cg.height, 640, roomID)
            try assertCleanTransparentRGBA(cg, requireBottomSeated: true, label: "cottage-\(roomID)")
        }

        for pose in HomeRasterArt.MascotPose.allCases {
            let mascot = try XCTUnwrap(HomeRasterArt.mascotImage(pose), "Missing \(pose.assetName)")
            let cg = try XCTUnwrap(mascot.cgImage)
            XCTAssertGreaterThanOrEqual(cg.width, 512, pose.rawValue)
            XCTAssertGreaterThanOrEqual(cg.height, 512, pose.rawValue)
            try assertCleanTransparentRGBA(cg, requireBottomSeated: true, label: pose.assetName)
        }

        for sfx in HomeSFX.allCases {
            XCTAssertNotNil(HomeSFX.url(for: sfx), "Missing Home audio \(sfx.rawValue)")
        }
    }

    private func assertCleanTransparentRGBA(_ cgImage: CGImage, requireBottomSeated: Bool, label: String) throws {
        let w = cgImage.width
        let h = cgImage.height
        let bytesPerRow = w * 4
        var rgba = [UInt8](repeating: 0, count: bytesPerRow * h)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let ctx = try XCTUnwrap(
            CGContext(
                data: &rgba,
                width: w,
                height: h,
                bitsPerComponent: 8,
                bytesPerRow: bytesPerRow,
                space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            )
        )
        ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: w, height: h))

        // Top corners must be completely transparent (zero rectangular backdrop box).
        XCTAssertEqual(rgba[3], 0, "\(label) top-left corner not transparent")
        XCTAssertEqual(rgba[(w - 1) * 4 + 3], 0, "\(label) top-right corner not transparent")

        var opaqueCount = 0
        var nearBlackCount = 0
        var bottomOpaqueCount = 0
        let bottomStartY = Int(Double(h) * 0.90)

        for y in stride(from: 0, to: h, by: 2) {
            let rowOffset = y * bytesPerRow
            for x in stride(from: 0, to: w, by: 2) {
                let i = rowOffset + x * 4
                let a = rgba[i + 3]
                if a >= 200 {
                    opaqueCount += 1
                    if y >= bottomStartY { bottomOpaqueCount += 1 }
                    if rgba[i] < 32 && rgba[i + 1] < 32 && rgba[i + 2] < 32 {
                        nearBlackCount += 1
                    }
                }
            }
        }

        XCTAssertGreaterThan(opaqueCount, 400, "\(label) unexpectedly empty")
        XCTAssertEqual(nearBlackCount, 0, "\(label) contains near-black interior pixels")
        if requireBottomSeated {
            XCTAssertGreaterThan(bottomOpaqueCount, 12, "\(label) floats above bottom baseline")
        }
    }
}

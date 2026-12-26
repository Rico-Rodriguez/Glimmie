import XCTest
import UIKit
@testable import Sugarwing

final class FittedPrintTests:XCTestCase {
    // Measure pigment before clipping, without the paper or either light.
    // Even a faint overshoot must fail instead of disappearing under the mask.
    @MainActor func testFittedCoverageAndRegistration() throws {
        let expected=Set([8,18].flatMap { i in [68,69,70,74].map { "\(i)-\($0)" } })
        XCTAssertEqual(Set(FittedPrint.hand.keys),expected)
        if !FittedPrint.handOnly {XCTAssertEqual(FittedPrint.catalog.count,456)}
        var count=0
        for (index,cells) in PrintFit.lines.enumerated() {
            let wide=PrintFit.wide(index)
            let sheet=index>=2*Sheet.allCases.count ? Sheet.pearl.rawValue+(wide ? Sheet.allCases.count:0):index
            let field=CGRect(x:16,y:16,width:wide ? 488:320,height:320)
            for cut in DieBook.shared.sheets[sheet] {
                let key="\(index)-\(cut.id)"
                if FittedPrint.handOnly && !expected.contains(key) {continue}
                try autoreleasepool {
                    let well=Well(cut,field:field,sheet:index,ink:.black)
                    let pose=try XCTUnwrap(well.fitted,key)
                    XCTAssertEqual(pose.entry.art,cells[cut.id]?.art)
                    let (left,right)=pose.lights
                    XCTAssertEqual(left.size,right.size)
                    let side=max(well.bounds.width,well.bounds.height)
                    for tier in pose.entry.tiers {
                        try autoreleasepool {
                            try checkTier(tier,of:pose,in:well)
                        }
                    }
                    if expected.contains(key) {
                        well.preparePrint(pixelsPerPoint:CGFloat(pose.entry.tiers.last!)/side)
                        let loose=well.makePiece(well.frame)
                        let seated=well.makePiece(well.frame,seated:true)
                        XCTAssertTrue(loose.image === seated.image)
                        let face=try XCTUnwrap(loose.image.cgImage)
                        XCTAssertGreaterThanOrEqual(max(face.width,face.height),pose.entry.tiers.last!-1)
                        XCTAssertEqual(loose.printRect,seated.printRect)
                    }
                    count+=1
                }
            }
        }
        XCTAssertEqual(count,FittedPrint.handOnly ? 8:464)
    }

    @MainActor private func checkTier(_ tier:Int,of pose:FittedPrint,in well:Well) throws {
        let label="\(pose.stem) at \(tier) px"
        let art=try XCTUnwrap(pose.pigment(tier).cgImage,label)
        XCTAssertEqual(max(art.width,art.height),tier,label)
        let scale=CGFloat(tier)/max(well.bounds.width,well.bounds.height)
        XCTAssertEqual(CGFloat(art.width),well.bounds.width*scale,accuracy:1,label)
        XCTAssertEqual(CGFloat(art.height),well.bounds.height*scale,accuracy:1,label)

        // Draw in the same die-local coordinates as Well. Give both rasters
        // a transparent gutter so a rounded edge cannot hide overshoot.
        let w=art.width+4,h=art.height+4
        let format=UIGraphicsImageRendererFormat()
        format.scale=1
        format.preferredRange = .standard
        let mask=UIGraphicsImageRenderer(size:CGSize(width:w,height:h),format:format).image { render in
            render.cgContext.translateBy(x:2,y:2)
            render.cgContext.scaleBy(x:scale,y:scale)
            UIColor.white.setFill()
            well.die.fill()
        }
        func pixels(_ image:CGImage,offset:Int) throws -> CGContext {
            let ctx=try XCTUnwrap(CGContext(data:nil,width:w,height:h,
                bitsPerComponent:8,bytesPerRow:w*4,space:CGColorSpaceCreateDeviceRGB(),
                bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue))
            ctx.clear(CGRect(x:0,y:0,width:w,height:h))
            ctx.draw(image,in:CGRect(x:offset,y:offset,width:image.width,height:image.height))
            return ctx
        }
        let a=try pixels(art,offset:2),m=try pixels(XCTUnwrap(mask.cgImage),offset:0)
        let ink=a.data!.assumingMemoryBound(to:UInt8.self)
        let paper=m.data!.assumingMemoryBound(to:UInt8.self)
        var printed=0,total=0,escaped=0
        for j in stride(from:3,to:w*h*4,by:4) {
            if paper[j]>=128 {total+=1}
            if ink[j]>=48 {printed+=1}
            if ink[j]>0 && paper[j]==0 {escaped+=1}
        }
        withExtendedLifetime((a,m)) {}
        let coverage=Double(printed)/Double(total)
        XCTAssertEqual(escaped,0,label)
        XCTAssertTrue((0.76...0.81).contains(coverage),"\(label) coverage \(coverage)")
    }
}

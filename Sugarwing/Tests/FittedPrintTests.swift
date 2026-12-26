import XCTest
import UIKit
@testable import Sugarwing

final class FittedPrintTests:XCTestCase {
    func testVinylHasFractionalContactAndTwoIndependentShoulders() {
        // Place the interface through pixel centres, then probe a scanline.
        func sample(_ left:CGFloat,_ right:CGFloat)->[UInt8] {
            var bytes=[UInt8](repeating:230,count:80*48*4)
            for a in stride(from:3,to:bytes.count,by:4) {bytes[a]=255}
            let p=[CGPoint(x:left,y:0),CGPoint(x:right,y:0),
                   CGPoint(x:right,y:48),CGPoint(x:left,y:48)]
            bytes.withUnsafeMutableBufferPointer {
                VinylRoll.render($0,width:80,height:48,points:p,pixelsPerUnit:3.2)
            }
            return Array(bytes[24*320..<25*320])
        }
        let a=sample(0,40.5),b=sample(40.5,80)
        for x in 25...55 {
            let alpha=Int(a[x*4+3])+Int(b[x*4+3])
            XCTAssertLessThanOrEqual(abs(alpha-255),1)
        }
        XCTAssertEqual(a[40*4+3],128)
        XCTAssertEqual(b[40*4+3],128)
        XCTAssertLessThan(a[39*4],a[36*4])
        XCTAssertLessThan(b[41*4],b[44*4])
        XCTAssertGreaterThan(b[45*4],a[35*4])
        XCTAssertGreaterThan(b[45*4],230)
        XCTAssertEqual(a[20*4],230)
        XCTAssertEqual(b[60*4],230)
    }

    func testRollLeavesClearStockBeyondTheShoulder() {
        for scale:CGFloat in [2,3,4] {
            let ink=VinylRoll.inkContact(edge:220*scale,unit:scale)
            XCTAssertLessThanOrEqual(ink.blur,0.8*scale)
            XCTAssertLessThan(ink.offset,0.2*scale)
            let cut=[CGPoint(x:0,y:0),CGPoint(x:64,y:0),CGPoint(x:64,y:64),CGPoint(x:0,y:64)]
            var bytes=[UInt8](repeating:0,count:64*64*4)
            let token:[UInt8]=[237,212,170,255]
            for p in stride(from:0,to:bytes.count,by:4) {
                for c in token.indices {bytes[p+c]=token[c]}
            }
            bytes.withUnsafeMutableBufferPointer {
                VinylRoll.render($0,width:64,height:64,points:cut,pixelsPerUnit:scale)
            }
            let row=32*64*4
            XCTAssertNotEqual(Array(bytes[row..<row+4]),token)
            for x in Int(ceil(3.25*scale-0.5))..<32 {
                let p=row+x*4
                XCTAssertEqual(Array(bytes[p..<p+4]),token)
            }
        }
    }

    func testMaterialIsIndependentOfThePrint() {
        let cut=[CGPoint(x:5.2,y:1.1),CGPoint(x:70.3,y:6.6),CGPoint(x:57.4,y:65.5),
                 CGPoint(x:25.5,y:48.7),CGPoint(x:1.4,y:52.8)]
        func proof(_ tone:UInt8)->[UInt8] {
            var bytes=[UInt8](repeating:tone,count:72*68*4)
            for p in stride(from:3,to:bytes.count,by:4) {bytes[p]=255}
            bytes.withUnsafeMutableBufferPointer {
                VinylRoll.render($0,width:72,height:68,points:cut,pixelsPerUnit:2)
            }
            return bytes
        }
        let black=proof(0),gray=proof(128),white=proof(255)
        var lit=0,partial=0
        for p in stride(from:0,to:black.count,by:4) {
            XCTAssertEqual(black[p+3],white[p+3])
            XCTAssertEqual(black[p+3],gray[p+3])
            if black[p+3]>0 && black[p+3]<255 {partial+=1}
            if black[p]>0 && black[p+3]==255 {lit+=1}
            // Reflected light is additive. The transmitted part scales
            // linearly with the stock color up to 8-bit rounding.
            for c in p..<(p+3) {
                let expected=Double(black[c])+(Double(white[c])-Double(black[c]))*128/255
                XCTAssertEqual(Double(gray[c]),expected,accuracy:1.01)
            }
        }
        XCTAssertGreaterThan(lit,0)
        XCTAssertGreaterThan(partial,0)
    }

    func testNewCutsShareOneCurveWithoutAnAsset() throws {
        let seam:[CGFloat]=[50,0,50,18,51,18,51,22,50,22,50,60]
        let reverse=stride(from:seam.count-2,through:0,by:-2).flatMap{[seam[$0],seam[$0+1]]}
        let sheet=VinylContour.sheet([9001:seam+[0,60,0,0],9002:reverse+[100,0,100,60]])
        func run(_ id:Int)throws->[CGPoint] {
            let v=try XCTUnwrap(sheet[id])
            let line=stride(from:0,to:v.count,by:2).map{CGPoint(x:v[$0],y:v[$0+1])}
            let start=try XCTUnwrap(line.firstIndex(of:CGPoint(x:50,y:0)))
            let end=try XCTUnwrap(line.firstIndex(of:CGPoint(x:50,y:60)))
            return Array(line[min(start,end)...max(start,end)])
        }
        let a=try run(9001),b=try run(9002)
        XCTAssertEqual(a,Array(b.reversed()))
        XCTAssertGreaterThan(a.count,2)
        XCTAssertLessThan(a.map(\.x).max()!,51)
    }

    @MainActor func testSharedEdgeTravelsWithThePaper() throws {
        let page=Sheet.fair.rawValue
        for wide in [false,true] {
            let layout=PrintFit.layout(page:page,wide:wide)
            let field=CGRect(x:16,y:16,width:wide ? 488:320,height:320)
            let pair=DieBook.shared.sheets[layout].filter { $0.id==38 || $0.id==44 }
            let wells=pair.map { Well($0,field:field,sheet:layout,ink:.black) }
            XCTAssertEqual(wells.count,2)
            let slots=Dictionary(uniqueKeysWithValues:wells.map { ($0.id,$0) })
            let a=try XCTUnwrap(slots[38]), b=try XCTUnwrap(slots[44])
            XCTAssertFalse(DieEdges.shared(a,b).isEmpty)
            if FittedPrint.handOnly {continue}
            let cuts=CutLines(frame:field)
            cuts.update(slots:slots,placed:[38,44])
            func count(_ path:UIBezierPath)->Int {
                var n=0
                path.cgPath.applyWithBlock { if $0.pointee.type == .moveToPoint {n+=1} }
                return n
            }
            XCTAssertEqual(count(cuts.edgePath),count(DieEdges.boundary(of:wells)))
            XCTAssertLessThan(count(cuts.edgePath),count(DieEdges.allEdges(of:wells)))
            for dx:CGFloat in [0,0.6,4] {
                let frames=[38:a.frame,44:b.frame.offsetBy(dx:dx,dy:0)]
                let box=a.frame.union(try XCTUnwrap(frames[44]))
                for lifted in [false,true] {
                    let stage=lifted ? box.applying(CGAffineTransform(scaleX:2,y:2)):box
                    let back=JoinedBacking([38,44],wells:slots,frames:frames,frame:stage,lifted:lifted)
                    XCTAssertEqual(back.bridges.count,dx>2 ? 0:1)
                    XCTAssertTrue(back.layer.sublayers?.allSatisfy { $0.contents==nil } == true)
                    XCTAssertGreaterThan(back.layer.shadowOpacity,0)
                }
            }
        }
    }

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
        let visual=UIGraphicsImageRenderer(size:CGSize(width:w,height:h),format:format).image { render in
            render.cgContext.translateBy(x:2,y:2)
            render.cgContext.scaleBy(x:CGFloat(art.width)/well.bounds.width,
                                     y:CGFloat(art.height)/well.bounds.height)
            UIColor.white.setFill()
            well.vinylDie.fill()
        }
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
        let v=try pixels(XCTUnwrap(visual.cgImage),offset:0)
        let vinyl=v.data!.assumingMemoryBound(to:UInt8.self)
        let ink=a.data!.assumingMemoryBound(to:UInt8.self)
        let paper=m.data!.assumingMemoryBound(to:UInt8.self)
        var printed=0,total=0,escaped=0,rolled=0,clipped=0
        for j in stride(from:3,to:w*h*4,by:4) {
            if vinyl[j]>=128 {rolled+=1}
            if ink[j]>0 && vinyl[j]==0 {clipped+=1}
            if paper[j]>=128 {total+=1}
            if ink[j]>=48 {printed+=1}
            if ink[j]>0 && paper[j]==0 {escaped+=1}
        }
        withExtendedLifetime((a,m,v)) {}
        XCTAssertEqual(clipped,0,label)
        let honey=pose.stem.hasPrefix("8-") || pose.stem.hasPrefix("18-")
        let range = honey ? 0.50...0.72 : 0.35...0.76
        XCTAssertTrue(range.contains(Double(printed)/Double(rolled)),label)
        let coverage=Double(printed)/Double(total)
        XCTAssertEqual(escaped,0,label)
        XCTAssertTrue(range.contains(coverage),"\(label) coverage \(coverage)")
    }
}

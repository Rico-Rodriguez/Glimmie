import XCTest
@testable import Sugarwing

final class SugarwingTests:XCTestCase {
    private var layouts:[[Cut]] {
        let base=DieBook.shared.sheets
        return base+[base[Sheet.pearl.rawValue],base[Sheet.pearl.rawValue+Sheet.allCases.count]]
    }

    func testEachAlbumPrintIsUniqueAndKeepsItsSlotWhenRotated() throws {
        var ids=Set<Int>()
        for page in Array(Sheet.allCases.indices)+[Scrapbook.shellPage] {
            let portrait=PrintFit.lines[PrintFit.layout(page:page,wide:false)]
            let wide=PrintFit.lines[PrintFit.layout(page:page,wide:true)]
            for (slot,cell) in portrait {
                XCTAssertEqual(wide[slot]?.art,cell.art)
                XCTAssertTrue(ids.insert(cell.art).inserted)
            }
        }
        XCTAssertEqual(ids,Set(Art.stickers.indices))
    }

    func testPreviousTourKeepsItsSlotsAndEarnedPrints() throws {
        let old=UserDefaults.standard.data(forKey:Scrapbook.key)
        defer {UserDefaults.standard.set(old,forKey:Scrapbook.key)}
        var book=Scrapbook()
        book.enter(Sheet.tour.rawValue)
        book.filled[7]=Set(book.sheet.places.prefix(7).map(\.id))
        book.ribbons=[3,4]
        book.gilded=[0,1]
        book.linkedThisRun=[3:[0,1]]
        var data=try XCTUnwrap(JSONSerialization.jsonObject(with:JSONEncoder().encode(book)) as? [String:Any])
        data.removeValue(forKey:"printEdition")
        UserDefaults.standard.set(try JSONSerialization.data(withJSONObject:data),forKey:Scrapbook.key)
        let restored=Scrapbook.restore()
        XCTAssertEqual(restored.placed,book.placed)
        XCTAssertEqual(restored.waiting,book.waiting)
        XCTAssertTrue(Set(restored.collection).isSuperset(of:0..<32))
        XCTAssertEqual(restored.gilded,[0,1,92,93])
        restored.save()
        XCTAssertEqual(Scrapbook.restore().collection,restored.collection)
    }

    func testReplayChangesOpeningAndRestoresIt() throws {
        var b=Scrapbook()
        for i in Sheet.allCases.indices {
            b.enter(i)
            let first=Set(b.waiting)
            b.replay()
            XCTAssertNotEqual(first,Set(b.waiting))
            let restored=try JSONDecoder().decode(Scrapbook.self,from:JSONEncoder().encode(b))
            XCTAssertEqual(restored.waiting,b.waiting)
        }
    }
    func testAssetsAreDemandLoadedOnce(){
        var requests=[Int]()
        let entries=IndexedAssets<Int>(68){ id in requests.append(id);return id }
        XCTAssertEqual(entries[39],39)
        XCTAssertEqual(entries[39],39)
        XCTAssertEqual(entries[4],4)
        XCTAssertEqual(requests,[39,4])
    }
    func testClearWeldFollowsTheInkThroughConcaveRecesses() throws {
        let format=UIGraphicsImageRendererFormat()
        format.scale=1
        let size=CGSize(width:256,height:256)
        let ink=UIGraphicsImageRenderer(size:size,format:format).image { ctx in
            UIColor.black.setFill()
            ctx.fill(CGRect(x:28,y:28,width:200,height:200))
            ctx.cgContext.clear(CGRect(x:84,y:62,width:144,height:132))
        }
        let film=Film(ink:try XCTUnwrap(ink.cgImage))
        let rim=film.rim
        let data=try XCTUnwrap(rim.dataProvider?.data)
        let pixels=try XCTUnwrap(CFDataGetBytePtr(data))
        let pad=(rim.width-256)/2
        func alpha(_ x:Int)->UInt8 {pixels[(128+pad)*rim.bytesPerRow+(x+pad)*4+3]}
        // 1.25 spec R5: the bevel band outside the ink fades over
        // 0.45 of the old radius (about 4.8 grid px here), so the
        // weld hugs the print: lit 3px into the notch, dark by 6px,
        // lit 4px out from the square's edge, dark by 5px.
        XCTAssertGreaterThan(alpha(87),0)
        XCTAssertLessThan(alpha(87),150)
        XCTAssertEqual(alpha(90),0)
        XCTAssertGreaterThan(alpha(24),0)
        XCTAssertEqual(alpha(23),0)
    }

    @MainActor func testFilmWidthForEveryPrintAndOrientation() {
        for (index,cuts) in layouts.enumerated() {
            let wide=PrintFit.wide(index)
            let rect=CGRect(x:0,y:0,width:wide ? 488:320,height:320)
            for cut in cuts {
                autoreleasepool {
                    let well=Well(cut,field:rect,sheet:index,ink:.black)
                    let rim=well.film.rim
                    let data=rim.dataProvider!.data!
                    let pixels=CFDataGetBytePtr(data)!
                    let w=well.printFace.cgImage!.width,h=well.printFace.cgImage!.height
                    let scale=well.film.gridScale
                    let width=Int((Double(w)*scale).rounded()),height=Int((Double(h)*scale).rounded())
                    let pad=(rim.width-width)/2
                    let ink=CGContext(data:nil,width:rim.width,height:rim.height,bitsPerComponent:8,
                        bytesPerRow:rim.width*4,space:CGColorSpaceCreateDeviceRGB(),
                        bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue)!
                    ink.draw(well.printFace.cgImage!,in:CGRect(x:pad,y:pad,width:width,height:height))
                    let colors=ink.data!.assumingMemoryBound(to:UInt8.self)
                    var left=rim.width,right=0,first=rim.width,last=0,peak:UInt8=0
                    for y in 0..<rim.height {
                        for x in 0..<rim.width {
                            if colors[(y*rim.width+x)*4+3]>=128 {left=min(left,x);right=max(right,x)}
                            let alpha=pixels[y*rim.bytesPerRow+x*4+3]
                            if alpha>0 {first=min(first,x);last=max(last,x);peak=max(peak,alpha)}
                        }
                    }
                    let span=Double(max(1,right-left+1))
                    for extensionWidth in [left-first,last-right] {
                        let fraction=Double(extensionWidth)/span
                        // 1.25 spec R5: band = 0.45 x the old
                        // 0.048 radius, so the rim reaches about
                        // 2.2 percent of the ink span past the ink.
                        XCTAssertTrue((0.012...0.035).contains(fraction),"layout \(index), id \(cut.id), rim \(fraction)")
                    }
                    XCTAssertLessThan(peak,32,"A dark or opaque inner ring returned")
                    withExtendedLifetime(data) {}
                }
            }
        }
    }
    func testSharedPaperEdgesCoverEveryLayout() throws {
        XCTAssertEqual(PrintFit.lines.count,layouts.count)
        for (sheet,cuts) in layouts.enumerated() {
            let cells=PrintFit.lines[sheet]
            XCTAssertEqual(Set(cells.keys),Set(cuts.map(\.id)))
            var connected=Set(cuts.prefix(1).map(\.id))
            for _ in cuts {
                let next=connected.flatMap { cells[$0]!.links }
                connected.formUnion(next)
            }
            XCTAssertEqual(connected,Set(cells.keys))
            for cut in cuts {
                let cell=try XCTUnwrap(cells[cut.id])
                XCTAssertEqual(PrintFit.sheets[sheet][cut.id]?.count,4)
                XCTAssertFalse(cell.die.isEmpty)
                XCTAssertTrue(cell.die.allSatisfy{$0.count>=6 && $0.count%2==0})
                XCTAssertFalse(cell.links.isEmpty)
                XCTAssertFalse(cell.links.contains(cut.id))
                XCTAssertEqual(cell.uv.count,49*49*4)
                XCTAssertEqual(cell.box.count,3)
                for id in cell.links {
                    XCTAssertTrue(cells[id]?.links.contains(cut.id)==true)
                }
            }
        }
    }

    // Compare the drawn recess with the approved garden, independently of
    // ReleasePaper's choice of resource. No guides or face stock belong here.
    @MainActor func testHoneyBackingShowsGardenWithoutGuides() throws {
        for wide in [false,true] {
            let sheet=PrintFit.layout(page:Sheet.honey.rawValue,wide:wide)
            let cuts=DieBook.shared.sheets[sheet]
            let field=CGRect(x:0,y:0,width:wide ? 488:320,height:320)
            var slots=[Int:Well]()
            for cut in cuts {slots[cut.id]=Well(cut,field:field,sheet:sheet,ink:.black)}
            let paper=ReleasePaper(frame:field)
            paper.design=PackDesign(Sheet.honey.rawValue)
            paper.layout=sheet
            paper.showGroup(cuts.map(\.id),slots:slots,outlines:true)
            XCTAssertTrue(paper.layer.sublayers?.isEmpty ?? true)
            let format=UIGraphicsImageRendererFormat()
            format.scale=1
            let renderer=UIGraphicsImageRenderer(size:field.size,format:format)
            let image=renderer.image { _ in paper.draw(field) }
            let garden=Art.image(wide ? "honey-underlay-wide":"honey-underlay","png")
            let reference=renderer.image { _ in garden.draw(in:field) }
            let actual=try rgbaBytes(image)
            let expected=try rgbaBytes(reference)
            let width=Int(field.width),height=Int(field.height)
            var samples=0,bright=0,sky=0,roofs=0,grass=0
            var red=0,green=0,blue=0
            for y in stride(from:48,to:height-48,by:4) {
                for x in stride(from:48,to:width-48,by:4) {
                    let p=CGPoint(x:CGFloat(x)+0.5,y:CGFloat(y)+0.5)
                    guard paper.missing.contains(p) else{continue}
                    let i=(y*width+x)*4
                    let r=Int(actual[i]),g=Int(actual[i+1]),b=Int(actual[i+2])
                    samples+=1
                    red+=abs(r-Int(expected[i]))
                    green+=abs(g-Int(expected[i+1]))
                    blue+=abs(b-Int(expected[i+2]))
                    if r>205 && g>193 && b>196 {bright+=1}
                    if abs(r-234)<=4 && abs(g-187)<=4 && abs(b-117)<=4 {sky+=1}
                    if abs(r-192)<=4 && abs(g-105)<=4 && abs(b-70)<=4 {roofs+=1}
                    if abs(r-125)<=4 && abs(g-158)<=4 && abs(b-105)<=4 {grass+=1}
                }
            }
            XCTAssertGreaterThan(samples,wide ? 5200:2900)
            // Allow fine backing fibres. Absolute errors cannot cancel out.
            XCTAssertLessThan(red,5*samples,"garden red on layout \(sheet)")
            XCTAssertLessThan(green,5*samples,"garden green on layout \(sheet)")
            XCTAssertLessThan(blue,5*samples,"garden blue on layout \(sheet)")
            XCTAssertGreaterThan(sky,500)
            XCTAssertGreaterThan(roofs,20)
            XCTAssertGreaterThan(grass,60)
            XCTAssertEqual(bright,0,"printed paper leaked into the recess")
            slots.values.forEach { $0.isHidden=true }
            paper.showGroup([],slots:slots,outlines:false)
            XCTAssertTrue(paper.missing.isEmpty)
        }
    }

    private func rgbaBytes(_ image:UIImage) throws -> [UInt8] {
        let cg=try XCTUnwrap(image.cgImage)
        let ctx=try XCTUnwrap(CGContext(data:nil,width:cg.width,height:cg.height,bitsPerComponent:8,
            bytesPerRow:cg.width*4,space:CGColorSpaceCreateDeviceRGB(),
            bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue))
        ctx.draw(cg,in:CGRect(x:0,y:0,width:cg.width,height:cg.height))
        let bytes=try XCTUnwrap(ctx.data).assumingMemoryBound(to:UInt8.self)
        return Array(UnsafeBufferPointer(start:bytes,count:cg.width*cg.height*4))
    }

    // Count only paper outside the printed character. A similarly coloured
    // illustration cannot stand in for the cream stock or the honeycomb ink.
    @MainActor func testHoneyFaceCarriesPaperTokenAndMotif() throws {
        for wide in [false,true] {
            let sheet=PrintFit.layout(page:Sheet.honey.rawValue,wide:wide)
            let field=CGRect(x:0,y:0,width:wide ? 488:320,height:320)
            for cut in DieBook.shared.sheets[sheet] {
                let well=Well(cut,field:field,sheet:sheet,ink:.black)
                let pixels=try rgbaBytes(well.face)
                let art=try rgbaBytes(well.printFace)
                guard pixels.count==art.count else{return XCTFail("face and art sizes differ")}
                var paperPixels=0,motifPixels=0
                for i in stride(from:0,to:pixels.count,by:4) where pixels[i+3]>200 && art[i+3]==0 {
                    let rgb=(pixels[i],pixels[i+1],pixels[i+2])
                    if rgb==(0xff,0xf9,0xeb) {paperPixels+=1}
                    if rgb==(0xed,0xd4,0xaa) || rgb==(0xee,0xd6,0xb3) {motifPixels+=1}
                }
                XCTAssertGreaterThan(paperPixels,0,"missing cream stock on layout \(sheet), piece \(cut.id)")
                XCTAssertGreaterThan(motifPixels,0,"missing Honey print on layout \(sheet), piece \(cut.id)")
            }
        }
    }


    @MainActor func testHeaderSlotAlsoPunchesThroughTheCardShadow() {
        let board=CGRect(x:0,y:0,width:360,height:440)
        let band=CGRect(x:0,y:-38,width:360,height:38)
        let slot=WrapperTop.slot(in:band).bounds
        let path=WrapperTop.cardShadowPath(board:board,bar:band.height)
        XCTAssertLessThan(slot.midX,band.midX)
        XCTAssertFalse(path.contains(CGPoint(x:slot.midX,y:slot.midY)))
        XCTAssertTrue(path.contains(CGPoint(x:band.midX,y:band.midY)))
        XCTAssertTrue(path.contains(CGPoint(x:board.midX,y:board.midY)))
    }

    @MainActor func testPaddedPearlRimPreservesInteriorJoins() {
        let board=CGRect(x:0,y:0,width:360,height:360)
        let field=board.insetBy(dx:18,dy:18)
        let wells=Sheet.pearl.places.map { Well($0,field:field,sheet:Sheet.pearl.rawValue,ink:.black) }
        let edge=DieEdges.boundary(of:wells)
        XCTAssertTrue(board.contains(edge.bounds))
        XCTAssertTrue(edge.bounds.contains(field))
        var inside=0
        edge.cgPath.applyWithBlock { element in
            if element.pointee.type == .moveToPoint,
               field.insetBy(dx:0.1,dy:0.1).contains(element.pointee.points[0]) {inside+=1}
        }
        XCTAssertEqual(inside,0,"a shared seam escaped onto the rim")
    }

    // 1.25 spec R4/R7 segment discipline: an edge shared by two
    // dies is not part of the union boundary, and the cut-line
    // set keeps it exactly once.
    @MainActor func testDieEdgesShareOnceAndBoundarySkipsShared() throws {
        let sheet=PrintFit.layout(page:Sheet.honey.rawValue,wide:false)
        let cuts=DieBook.shared.sheets[Sheet.honey.rawValue]
        let field=CGRect(x:0,y:0,width:320,height:320)
        var slots=[Int:Well]()
        for cut in cuts {slots[cut.id]=Well(cut,field:field,sheet:sheet,ink:.black)}
        func segments(_ path:UIBezierPath)->Int {
            var n=0
            path.cgPath.applyWithBlock { e in
                if e.pointee.type == .moveToPoint {n+=1}
            }
            return n
        }
        let first=cuts[0]
        let a=try XCTUnwrap(slots[first.id])
        let linked=try XCTUnwrap(PrintFit.lines[sheet][first.id]).links
        let b=try XCTUnwrap(slots[try XCTUnwrap(linked.first)])
        let soloA=segments(DieEdges.boundary(of:[a]))
        let soloB=segments(DieEdges.boundary(of:[b]))
        let pair=segments(DieEdges.boundary(of:[a,b]))
        let all=segments(DieEdges.allEdges(of:[a,b]))
        XCTAssertLessThan(pair,soloA+soloB,"shared edge stayed on the union boundary")
        XCTAssertGreaterThan(all,pair,"shared edge missing from the cut set")
        XCTAssertEqual(all-pair,(soloA+soloB-pair)/2,"shared edges must be kept exactly once")
    }

    func testPrintFitsItsSharedCutAndPreservesItsOriginalSlot() throws {
        let sheets = layouts
        XCTAssertEqual(PrintFit.sheets.count,sheets.count)
        for (index,cuts) in sheets.enumerated() {
            let wide = PrintFit.wide(index)
            let rect = CGRect(x:0,y:0,width:wide ? 976:640,height:640)
            XCTAssertEqual(Set(PrintFit.sheets[index].keys),Set(cuts.map(\.id)))
            for cut in cuts {
                let fit = PrintFit.rect(cut,sheet:index)
                let pitch=sqrt(rect.width*rect.height/CGFloat(cuts.count))
                XCTAssertGreaterThan(fit.width,pitch*0.35)
                XCTAssertLessThan(fit.width,pitch*1.8)
                let ink=CGPoint(x:fit.midX,y:fit.midY)
                let cell=try XCTUnwrap(PrintFit.lines[index][cut.id])
                let edge=DieBook.path(cell.die[0],in:rect,wide:wide,stage:true)
                if PrintFit.outlines[index] != nil {
                    // Offset-die pass: the Honey prints were
                    // re-fit into the A2 contour field, so the
                    // shared cut is an offset of the print's new
                    // pose, not of its original slot. The cell's
                    // own ink box centre (the rect here is the
                    // sheet rect, so sheet units map 1:1) rides
                    // inside the full cut, all of its rings.
                    let full=UIBezierPath()
                    full.usesEvenOddFillRule=true
                    for ring in cell.die {
                        full.append(DieBook.path(ring,in:rect,wide:wide,stage:true))
                    }
                    XCTAssertTrue(full.contains(CGPoint(x:cell.box[0],y:cell.box[1])),
                                  "box centre outside its offset die on layout \(index)")
                } else {
                    XCTAssertTrue(edge.bounds.contains(ink))
                }
                XCTAssertTrue(rect.insetBy(dx:-0.001,dy:-0.001).contains(edge.bounds))
                XCTAssertEqual(fit.width,fit.height)
                XCTAssertTrue(cut.path(in:rect,wide:wide).contains(ink))
            }
        }
    }
    // Offset-die pass (A2): every Honey layout carries its
    // sheet outline, one closed contour whose rim to the card
    // edge stays inside A2's 50 to 145u band, with the top,
    // right and bottom run splits ordered around the path.
    func testHoneyOutlinesFrameTheField() throws {
        for layout in [8,18] {
            let outline=try XCTUnwrap(PrintFit.outlines[layout])
            XCTAssertEqual(outline.size[1],640)
            XCTAssertEqual(outline.splits.count,3)
            XCTAssertTrue(outline.splits[0]>0 && outline.splits[0]<outline.splits[1]
                          && outline.splits[1]<outline.splits[2]
                          && outline.splits[2]<outline.points.count/2)
            let w=outline.size[0]
            for i in stride(from:0,to:outline.points.count,by:2) {
                let x=outline.points[i],y=outline.points[i+1]
                let rim=min(x,w-x,y,640-y)/0.54
                XCTAssertGreaterThanOrEqual(rim,45,"rim \(rim)u on layout \(layout)")
                XCTAssertLessThanOrEqual(rim,150,"rim \(rim)u on layout \(layout)")
            }
        }
    }
    // Rasterise a sheet-space path at unit scale (one pixel
    // per sheet unit) into a filled mask, even-odd like the
    // app's own die paths.
    private func sheetMask(_ path:UIBezierPath,width:Int,height:Int)->[Bool] {
        let format=UIGraphicsImageRendererFormat()
        format.scale=1;format.opaque=true
        let image=UIGraphicsImageRenderer(size:CGSize(width:width,height:height),format:format).image { ctx in
            UIColor.black.setFill();ctx.fill(CGRect(x:0,y:0,width:width,height:height))
            UIColor.white.setFill();path.fill()
        }
        let cg=image.cgImage!
        let ctx=CGContext(data:nil,width:width,height:height,bitsPerComponent:8,bytesPerRow:width*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue)!
        ctx.draw(cg,in:CGRect(x:0,y:0,width:width,height:height))
        let px=ctx.data!.assumingMemoryBound(to:UInt8.self)
        return (0..<width*height).map{px[$0*4]>127}
    }
    private func inkPixels(_ image:UIImage)->Int {
        let cg=image.cgImage!
        let n=cg.width
        let ctx=CGContext(data:nil,width:n,height:n,bitsPerComponent:8,bytesPerRow:n*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue)!
        ctx.draw(cg,in:CGRect(x:0,y:0,width:n,height:n))
        let px=ctx.data!.assumingMemoryBound(to:UInt8.self)
        var count=0
        for i in 0..<n*n where px[i*4+3]>=48 {count+=1}
        return count
    }
    // Offset-die pass (A1/A2): every Honey die stays inside
    // its sheet outline, and the offset model's ink-to-die
    // coverage lands in A1's band. The pipeline measures the
    // band exactly (0.58 pooled, 0.50 to 0.72 per piece); the
    // bands here are widened for this test's unit-scale raster
    // and its mesh-free ink estimate from the subject atlas.
    func testHoneyDiesStayInsideOutlineAndCover() throws {
        for layout in [8,18] {
            let outline=try XCTUnwrap(PrintFit.outlines[layout])
            let wide=outline.wide
            let w=wide ? 976:640
            let rect=CGRect(x:0,y:0,width:w,height:640)
            let field=sheetMask(outline.path(in:rect),width:w,height:640)
            let cells=PrintFit.lines[layout]
            var inkTotal=0.0,dieTotal=0.0
            for (id,cell) in cells {
                let die=UIBezierPath()
                die.usesEvenOddFillRule=true
                for ring in cell.die {
                    die.append(DieBook.path(ring,in:rect,wide:wide,stage:true))
                }
                let dm=sheetMask(die,width:w,height:640)
                var area=0
                for i in dm.indices where dm[i] {
                    XCTAssertTrue(field[i],"die \(id) escapes the contour on layout \(layout)")
                    area+=1
                }
                let subject=Art.subjects[cell.art]
                let scale=cell.box[2]/CGFloat(subject.side)
                let ink=Double(inkPixels(Art.stickers[cell.art]))*Double(scale*scale)
                let cover=ink/Double(area)
                XCTAssertGreaterThanOrEqual(cover,0.40,"piece \(id) cover \(cover) on layout \(layout)")
                XCTAssertLessThanOrEqual(cover,0.85,"piece \(id) cover \(cover) on layout \(layout)")
                inkTotal+=ink;dieTotal+=Double(area)
            }
            XCTAssertGreaterThanOrEqual(inkTotal/dieTotal,0.50,"pooled cover on layout \(layout)")
        }
    }
    func testSheetsAndAtlas(){
        let ids=Sheet.allCases.filter{$0 != .party && $0 != .tour && $0 != .fair}.flatMap{$0.places.map(\.id)}
        XCTAssertEqual(ids.sorted(),Array(0..<92))
        XCTAssertEqual(Art.stickers.count,232)
        XCTAssertEqual(Art.subjects.count,Art.stickers.count)
        for sheet in Sheet.allCases {
            XCTAssertTrue(sheet.places.contains{$0.id==sheet.mascot})
            let ids=sheet.places.map(\.id)
            for deal in sheet.deals {
                XCTAssertEqual(deal.flatMap{$0}.sorted(),ids.sorted())
                for group in deal {
                    XCTAssertTrue((2...6).contains(group.count))
                    var found=Set(group.prefix(1))
                    for _ in group {
                        for p in sheet.places where found.contains(p.id) {
                            found.formUnion(Set(p.links).intersection(group))
                        }
                    }
                    XCTAssertEqual(found,Set(group))
                }
            }
            for wide in [true,false] {
                let rect=CGRect(x:0,y:0,width:wide ? 720:360,height:wide ? 390:532)
                let cuts=DieBook.shared.sheets[sheet.rawValue+(wide ? Sheet.allCases.count:0)]
                XCTAssertEqual(Set(cuts.map(\.id)),Set(ids))
                if sheet.rawValue>=4 {
                    for batch in sheet.deals.flatMap({$0}) {
                        var connected=Set(batch.prefix(1))
                        for _ in batch {
                            for p in cuts where connected.contains(p.id) {
                                connected.formUnion(Set(p.links).intersection(batch))
                            }
                        }
                        XCTAssertEqual(connected,Set(batch))
                    }
                }
                var area:CGFloat=0
                for cut in cuts {
                    let points=cut.line
                    XCTAssertTrue(rect.insetBy(dx:-1,dy:-1).contains(cut.path(in:rect,wide:wide).bounds))
                    var twice:CGFloat=0
                    for i in stride(from:0,to:points.count,by:2){
                        let j=(i+2)%points.count
                        twice += points[i]*points[j+1]-points[j]*points[i+1]
                    }
                    area+=abs(twice)*0.5
                }
                // The die now follows the artwork around the perimeter.
                // Count every physical segment twice, once on each side
                // or once on a piece and once on the outer liner.
                let rim = DieBook.shared.rims[sheet.rawValue+(wide ? Sheet.allCases.count:0)]
                var segments = [[CGFloat]:Int]()
                var outlineArea: CGFloat = 0
                for line in cuts.map(\.line) + [rim] {
                    var signed: CGFloat = 0
                    for i in stride(from:0,to:line.count,by:2) {
                        let j = (i+2) % line.count
                        let a = [line[i],line[i+1]], b = [line[j],line[j+1]]
                        let key = a.lexicographicallyPrecedes(b) ? a+b : b+a
                        segments[key,default:0] += 1
                        signed += a[0]*b[1] - a[1]*b[0]
                    }
                    outlineArea = abs(signed)/2
                }
                XCTAssertTrue(segments.values.allSatisfy { $0 == 2 })
                XCTAssertEqual(area,outlineArea,accuracy:0.01)
                let total: CGFloat = wide ? 976*640 : 640*804
                XCTAssertGreaterThan(area, total*0.85)
                XCTAssertLessThan(area, total*0.98)
            }
        }
    }
    func testSinglePackReset() throws {
        var b=Scrapbook()
        b.enter(3);b.filled[3]=[0,5,8,11,18,24]
        b.enter(4);b.unsealed=[3,4];b.opened=true
        b.filled[4]=[33,34];b.ribbons=[4]
        let first=b.groups?[4]?.first
        b.resetCurrent()
        let saved=try JSONDecoder().decode(Scrapbook.self,from:JSONEncoder().encode(b))
        XCTAssertTrue(saved.opened)
        XCTAssertEqual(saved.unsealed,[3,4])
        XCTAssertEqual(saved.ribbons,[4])
        XCTAssertEqual(saved.placed.count,0)
        XCTAssertNotEqual(saved.groups?[4]?.first,first)
        XCTAssertEqual(saved.filled[3],[0,5,8,11,18,24])
    }
    func testOldProgressAndPeeling(){
        var b=Scrapbook();b.filled[3]=[0,5,8,11,18];b.enter(3)
        XCTAssertEqual(b.placed.count,5)
        XCTAssertTrue(Set(b.waiting).isDisjoint(with:b.placed))
        b.lift(5);XCTAssertEqual(b.waiting.first,5)
        XCTAssertEqual(b.placed.count,4)
    }
    func testGame(){
        var b=Scrapbook()
        for sheet in Sheet.allCases {
            b.enter(sheet.rawValue)
            for _ in sheet.places {
                guard let id=b.waiting.first else{return XCTFail("no active cluster")}
                let slot=CGRect(x:0,y:0,width:100,height:100)
                XCTAssertFalse(b.choose(id,center:.zero,slot:slot))
                XCTAssertTrue(b.choose(id,center:CGPoint(x:50,y:50),slot:slot))
                XCTAssertFalse(b.choose(id,center:CGPoint(x:50,y:50),slot:slot))
            }
            XCTAssertTrue(b.complete)
        }
        XCTAssertEqual(b.ribbons.count,Sheet.allCases.count)
        b.replay();XCTAssertEqual(b.waiting.count,5)
        XCTAssertEqual(b.ribbons.count,Sheet.allCases.count)
    }
    func testRestore(){
        let old=UserDefaults.standard.data(forKey:Scrapbook.key)
        defer {UserDefaults.standard.set(old,forKey:Scrapbook.key)}
        var b=Scrapbook();b.enter(3);b.replay()
        let id=b.waiting[0]
        XCTAssertTrue(b.choose(id,center:CGPoint(x:10,y:10),slot:CGRect(x:0,y:0,width:20,height:20)))
        b.save()
        let c=Scrapbook.restore()
        XCTAssertEqual(c.waiting,b.waiting);XCTAssertEqual(c.placed,[id])
        XCTAssertEqual(c.page,3)
    }
    func testOpenShelfAndMilestonesFromOldAlbumsAndReplay() throws {
        var b=Scrapbook()
        b.enter(4)
        XCTAssertEqual(Set(Sheet.shelf),Set(Sheet.allCases))
        for sheet in Sheet.shelf {
            b.enter(sheet.rawValue)
            XCTAssertEqual(b.sheet,sheet)
            XCTAssertFalse(b.waiting.isEmpty)
        }
        b.enter(4)
        b.ribbons=[4]
        let data=try JSONEncoder().encode(b)
        b=try JSONDecoder().decode(Scrapbook.self,from:data)
        XCTAssertEqual(b.nextPage,Sheet.invitations.rawValue)
        XCTAssertEqual(b.collection.count,12)
        b.resetCurrent()
        XCTAssertTrue(Sheet.shelf.contains(.honey))
        XCTAssertEqual(b.stars,1)
        b.ribbons=[0,3,4]
        XCTAssertEqual(b.nextPage,Sheet.treats.rawValue)
        XCTAssertEqual(b.collection.count,52)
        b.ribbons=Set(Sheet.allCases.indices)
        XCTAssertEqual(b.nextPage,Scrapbook.shellPage)
        XCTAssertEqual(b.collection.count,220)
        b.ribbons.insert(Scrapbook.shellPage)
        XCTAssertEqual(b.collection.count,232)
        XCTAssertNil(b.nextPage)
    }
    func testEveryUnlockIsReachableAndOldSavesStayPlayable() throws {
        var b=Scrapbook()
        XCTAssertEqual(b.unfinished,[0,1,4])
        XCTAssertFalse(b.openPage(9))
        XCTAssertEqual(b.homePages,[0,1,4,5])
        var visited=Set<Int>()
        let slot=CGRect(x:0,y:0,width:50,height:50)
        while let page=b.nextPage {
            guard visited.insert(page).inserted else{return XCTFail("Replay picked ahead of unfinished work")}
            XCTAssertTrue(b.openPage(page))
            XCTAssertLessThanOrEqual(b.homePages.count,6)
            XCTAssertEqual(Set(b.catalog),Set(Scrapbook.ladder))
            for _ in b.sheet.places {
                let tile=try XCTUnwrap(b.waiting.first)
                XCTAssertTrue(b.choose(tile,center:CGPoint(x:25,y:25),slot:slot))
            }
            if page == Sheet.pearl.rawValue {
                XCTAssertTrue(b.pendingPacks?.contains(5)==true)
                XCTAssertTrue(b.homePages.contains(5))
            }
        }
        XCTAssertEqual(visited.count,11)
        var old=Scrapbook()
        old.unsealed=[9];old.filled[7]=[56]
        XCTAssertTrue(old.openPage(9))
        XCTAssertTrue(old.openPage(7))
        XCTAssertFalse(old.openPage(8))
    }

    func testGoldRequiresAGroupAndSurvivesReplay() throws {
        var b=Scrapbook()
        b.enter(4)
        b.award([32,33]);XCTAssertTrue(b.collection.isEmpty)
        b.filled[4]=[32,33]
        b.award([32]);XCTAssertTrue(b.collection.isEmpty)
        b.award([32,33]);b.resetCurrent()
        let saved=try JSONDecoder().decode(Scrapbook.self,from:JSONEncoder().encode(b))
        XCTAssertEqual(saved.bestLinks?[4],2)
        XCTAssertEqual(saved.collection,[32,33])
        XCTAssertEqual(saved.stars,0)
        XCTAssertTrue(saved.placed.isEmpty)
    }
    func testFinalGroupBonusAndLegacyTally() throws {
        let legacy=Data(#"{"stickers":12,"usedHint":false,"unlocked":8}"#.utf8)
        XCTAssertEqual(try JSONDecoder().decode(SheetScore.self,from:legacy).total,1584)
        var b=Scrapbook()
        b.enter(4)
        let all=Set(b.sheet.places.map(\.id))
        b.filled[4]=all.subtracting([32,33])
        let slot=CGRect(x:0,y:0,width:64,height:64)
        for id in [32,33] {
            XCTAssertTrue(b.choose(id,center:CGPoint(x:32,y:32),slot:slot,joining:[32,33]))
        }
        XCTAssertEqual(b.score?.total,1370)
        b.award([32,33])
        b=try JSONDecoder().decode(Scrapbook.self,from:JSONEncoder().encode(b))
        XCTAssertEqual(b.linkedThisRun?[4]?.count,2)
        XCTAssertEqual(b.score?.linkBonus,50)
        b.resetCurrent()
        XCTAssertNil(b.linkedThisRun?[4])
        XCTAssertEqual(b.bestScores?[4],1370)
        XCTAssertEqual(b.gilded,[32,33])
    }
    func testScoringIsPerSheetAndSurvivesRestart() throws {
        var book = Scrapbook()
        let slot = CGRect(x:0,y:0,width:80,height:80)
        func solve(_ b: inout Scrapbook) {
            for _ in b.sheet.places {
                guard let id = b.waiting.first else {break}
                XCTAssertTrue(b.choose(id,center:CGPoint(x:40,y:40),slot:slot))
            }
            XCTAssertTrue(b.complete)
        }
        book.enter(Sheet.treats.rawValue)
        book.markHint()
        book.enter(Sheet.pearl.rawValue)
        solve(&book)
        let first = try XCTUnwrap(book.score)
        XCTAssertEqual(first.base,1200)
        XCTAssertEqual(first.discovery,120)
        XCTAssertEqual(first.reward,0)
        XCTAssertEqual(first.task?.after,1)
        XCTAssertEqual(book.albumScore,1320)
        book.lift(32);solve(&book)
        XCTAssertEqual(book.albumScore,1320)
        book.enter(Sheet.treats.rawValue)
        book = try JSONDecoder().decode(Scrapbook.self,from:JSONEncoder().encode(book))
        XCTAssertNil(book.score)
        solve(&book)
        XCTAssertEqual(book.score?.reward,220)
        XCTAssertEqual(book.score?.total,1320)
        XCTAssertEqual(book.albumScore,2640)
        book.resetCurrent()
        XCTAssertNil(book.score)
        XCTAssertEqual(book.albumScore,2640)
        solve(&book)
        XCTAssertEqual(book.score?.total,1210)
        XCTAssertEqual(book.albumScore,2640)
        book.enter(Sheet.star.rawValue)
        book.markHint();solve(&book)
        XCTAssertEqual(book.score?.reward,0)
        XCTAssertEqual(book.score?.total,1200)
    }
}

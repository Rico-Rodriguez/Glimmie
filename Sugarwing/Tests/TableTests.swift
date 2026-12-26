import XCTest
import Metal
@testable import Sugarwing

@MainActor final class TableTests:XCTestCase {
    // UIKit still dispatches the completion on a subsequent run-loop turn
    // when duration is zero. Wait for the same gate used by real gestures.
    func settle(_ g:Game)->Bool {
        let deadline=Date(timeIntervalSinceNow:2)
        while g.lock && Date()<deadline {
            RunLoop.main.run(until:Date(timeIntervalSinceNow:0.01))
        }
        return !g.lock
    }
    func testCollectionAndPickupNamesUseTheSameCast() {
        XCTAssertEqual(Art.names.count,Art.subjects.count)
        for (id,name) in [69:"Honey pot",73:"Honeycomb",78:"Beekeeper bee",164:"Branching coral"] {
            XCTAssertEqual(Art.names[id],name)
        }
        XCTAssertEqual(PrintFit.art(36,page:Scrapbook.shellPage),164)
    }
    func testFoilBothEdgesAndInterruptedPull(){
        for reverse in [true,false] {
            var tear=Tear()
            let x:CGFloat=reverse ? 280:20
            let sign:CGFloat=reverse ? -1:1
            let a=CGPoint(x:x,y:10)
            tear.begin(a,width:300)
            tear.pull(a.offset(100*sign,-16),width:300)
            let part=tear.fraction
            XCTAssertGreaterThan(part,0.3);XCTAssertLessThan(part,0.5)
            tear.pull(a,width:300);XCTAssertEqual(tear.fraction,part)
            tear.begin(a,width:300)
            tear.pull(a.offset(230*sign,0),width:300)
            XCTAssertEqual(tear.fraction,1)
        }
        XCTAssertEqual(Art.packets.count,Sheet.allCases.count+1)
    }
    // The counter alone used to read zero while nearly the entire puzzle
    // was visible. Check both the Metal input and actual UIKit hierarchy.
    private func checkSheet(_ g:Game,file:StaticString=#filePath,line:UInt=#line){
        let printed=g.board.subviews.compactMap{$0 as? Vinyl}.map(\.id)
        XCTAssertEqual(printed.sorted(),g.book.placed.sorted(),file:file,line:line)
        XCTAssertEqual(Set(g.stuck.keys),g.book.placed,file:file,line:line)
        XCTAssertEqual(Set(g.loose.keys).union(g.parked.keys),Set(g.book.waiting),file:file,line:line)
        XCTAssertTrue(Set(g.loose.keys).isDisjoint(with:g.parked.keys),file:file,line:line)
        XCTAssertEqual((g.board as? ReleasePaper)?.active,Set(g.book.waiting),file:file,line:line)
        XCTAssertTrue(g.book.placed.isDisjoint(with:g.loose.keys),file:file,line:line)
        XCTAssertNotNil((g.board as? ReleasePaper)?.linerPrint,file:file,line:line)
        XCTAssertEqual(g.toolsBar.subviews.count,2,file:file,line:line)
        XCTAssertTrue(g.toolsBar.subviews.allSatisfy { $0 is UIButton },file:file,line:line)
        if !g.book.complete {XCTAssertNil(g.tableRunner,file:file,line:line)}
        XCTAssertTrue(g.view.subviews.contains { ($0 as? UIImageView)?.image === Art.desk },file:file,line:line)
        XCTAssertEqual(g.countLabel.text,"\(g.book.placed.count)/\(g.book.sheet.places.count)",file:file,line:line)
    }
    func testResetAfterFirstGroupAndRelaunch() throws {
        let backup=UserDefaults.standard.data(forKey:Scrapbook.key)
        let animations=UIView.areAnimationsEnabled
        UIView.setAnimationsEnabled(false)
        defer {
            UIView.setAnimationsEnabled(animations)
            UserDefaults.standard.set(backup,forKey:Scrapbook.key)
        }
        let g=Game()
        g.loadViewIfNeeded();g.foley.quiet=true
        g.view.frame=CGRect(x:0,y:0,width:390,height:810)
        g.view.setNeedsLayout();g.view.layoutIfNeeded()
        g.book=Scrapbook();g.book.enter(3);g.book.opened=true
        g.book.filled[4]=[32,33];g.book.unsealed=[3,4]
        g.rebuild();checkSheet(g)
        let first=g.book.waiting
        XCTAssertEqual(first.count,6)
        for id in first {
            let piece=try XCTUnwrap(g.loose[id])
            g.start(id,g.trayContent.convert(piece.center,to:g.view))
            let r=g.target(id),p=CGPoint(x:r.midX,y:r.midY+g.liftDistance)
            g.move(p);g.drop(p)
            guard settle(g) else{return XCTFail("Placement unfinished")}
            checkSheet(g)
            for remaining in first where g.loose[remaining] != nil {
                let next=try XCTUnwrap(g.loose[remaining])
                XCTAssertEqual(next.convert(next.bounds,to:g.view).width,g.target(remaining).width,accuracy:0.01)
            }
        }
        g.book=Scrapbook.restore();g.rebuild()
        XCTAssertEqual(Set(g.stuck.keys),Set(first));checkSheet(g)
        g.restartSheet()
        XCTAssertTrue(g.stuck.isEmpty);checkSheet(g)
        g.book=Scrapbook.restore();g.rebuild()
        XCTAssertTrue(g.book.opened)
        XCTAssertTrue(g.stuck.isEmpty)
        XCTAssertEqual(g.book.filled[4],[32,33])
        checkSheet(g)
    }
    func testPackToSheet() throws {
        let original=UserDefaults.standard.data(forKey:Scrapbook.key)
        let animations=UIView.areAnimationsEnabled
        UIView.setAnimationsEnabled(false)
        defer {
            UIView.setAnimationsEnabled(animations)
            UserDefaults.standard.set(original,forKey:Scrapbook.key)
        }
        let g=Game()
        g.loadViewIfNeeded()
        g.foley.quiet=true
        g.view.frame=CGRect(x:0,y:0,width:390,height:790)
        g.view.setNeedsLayout();g.view.layoutIfNeeded()
        for i in Sheet.allCases.indices {
            g.book=Scrapbook();g.book.enter(i);g.book.opened=false
            g.rebuild()
            let pack=try XCTUnwrap(g.wrapper)
            XCTAssertNotNil(pack.foil)
            XCTAssertTrue(g.stage.isHidden)
            let sheet=g.board
            let start=CGPoint(x:5,y:20)
            pack.begin(start)
            pack.pull(start.offset(pack.bounds.width*0.45,-3))
            XCTAssertFalse(g.book.opened)
            pack.begin(start)
            pack.pull(start.offset(pack.bounds.width*0.55,-5))
            XCTAssertTrue(g.book.opened)
            XCTAssertTrue(sheet === g.board)
            XCTAssertFalse(g.stage.isHidden)
            checkSheet(g)
            XCTAssertTrue(g.stuck.isEmpty)
            XCTAssertTrue(Scrapbook.restore().unsealed?.contains(i)==true)
            XCTAssertNil(g.surface)
            XCTAssertNil(g.traySurface)
            XCTAssertFalse(g.countLabel.isDescendant(of:g.view))
            XCTAssertEqual(Set(g.loose.keys),Set(g.book.waiting))
            XCTAssertFalse(g.loose.isEmpty)
            XCTAssertFalse(g.lock)
        }
    }
    func testShutterIgnoresIdleFramesCutsAndTeleports() {
        var shutter=Shutter()
        XCTAssertEqual(shutter.sample(.zero,at:0),.zero)
        let p=CGPoint(x:40,y:0)
        XCTAssertEqual(shutter.sample(p,at:0.016).x,3.2,accuracy:0.001)
        XCTAssertEqual(shutter.sample(p,at:0.033),.zero)
        XCTAssertEqual(shutter.sample(.zero,at:1),.zero)
        XCTAssertEqual(shutter.sample(CGPoint(x:200,y:0),at:1.016),.zero)
    }
    func testDepthAndShader() throws {
        let engine=try XCTUnwrap(PuffEngine.shared)
        XCTAssertEqual(engine.indexCount,64*64*6)
        XCTAssertEqual(engine.studio.room.pixelFormat,.rgba16Float)
        XCTAssertEqual(engine.studio.room.mipmapLevelCount,7)
        for id in Art.stickers.indices {
            let z=Relief.all[id].depth
            XCTAssertEqual(z.min(),0)
            XCTAssertGreaterThan(z.max() ?? 0,170)
            let maps=try XCTUnwrap(engine.maps(id))
            XCTAssertEqual(maps.0.pixelFormat,.rgba8Unorm)
            let subject=Art.subjects[id]
            XCTAssertEqual(maps.1.width,subject.side)
            let seed=subject.seed
            var pixel:UInt32=0
            maps.1.getBytes(&pixel,bytesPerRow:4,from:MTLRegionMake2D(seed%subject.side,seed/subject.side,1,1),mipmapLevel:0)
            XCTAssertGreaterThan(pixel >> 24,127,"Empty subject at index \(id)")
        }
    }
    func testTeaCakeSharesOnePhysicalOutlineFromDrawerToSeat() throws {
        let game=Game()
        game.loadViewIfNeeded();game.foley.quiet=true
        game.view.frame=CGRect(x:0,y:0,width:402,height:874)
        game.view.setNeedsLayout();game.view.layoutIfNeeded()
        game.book=Scrapbook();game.book.enter(Sheet.treats.rawValue)
        game.book.opened=true
        let ids=[6,11,20,23,25,27]
        let rest=game.book.sheet.places.map(\.id).filter{!ids.contains($0)}
        game.book.groups?[Sheet.treats.rawValue]=[ids,rest]
        game.rebuild()
        let cake=try XCTUnwrap(game.loose[6])
        let well=try XCTUnwrap(game.slots[6])
        // 1.25 spec R9: the tray is a single strip and every piece
        // rests at board scale, rotation 0. All centres share one
        // cross coordinate, and the tray scale is exactly 1 for
        // every tile (the spec allows 1.00 ± 0.02), where the old
        // fit-ratio shrink once produced a shared smaller scale.
        let tray=game.loose.values.map{ $0.center.y }
        XCTAssertEqual(try XCTUnwrap(tray.max())-(try XCTUnwrap(tray.min())),0,accuracy:0.001)
        for tile in game.loose.values {
            XCTAssertEqual(tile.transform.a,1,accuracy:0.001,"tray tile is rotated or scaled")
            XCTAssertEqual(tile.transform.b,0,accuracy:0.001,"tray tile is rotated or scaled")
        }
        let scale=cake.bounds.width/well.bounds.width
        XCTAssertEqual(scale,1,accuracy:0.02,"tray scale must equal board scale")
        for id in ids {
            let tile=try XCTUnwrap(game.loose[id])
            let slot=try XCTUnwrap(game.slots[id])
            XCTAssertEqual(tile.bounds.width/slot.bounds.width,scale,accuracy:0.001,"id \(id) does not share the tray scale")
            XCTAssertGreaterThan(tile.bounds.width,44,"id \(id) tray tile too small to tap")
        }
        game.zoom.setZoomScale(1.5,animated:false)
        let start=game.trayContent.convert(cake.center,to:game.view)
        game.start(6,start)
        let held=try XCTUnwrap(game.grabbed)
        let original=held.bounds
        for distance in stride(from:5,through:250,by:5) {
            game.move(start.offset(0,-CGFloat(distance)))
            XCTAssertEqual(held.bounds,original)
            XCTAssertNil(held.cap)
        }
        XCTAssertEqual(held.bounds.width,game.target(6).width,accuracy:0.001)
        XCTAssertTrue(held.image === well.makePiece(well.frame,seated:true).image)
        game.putBack()
        XCTAssertTrue(settle(game))
    }
    func testDetachedPieceStaysLooseUntilRelease() throws {
        let game=Game()
        game.loadViewIfNeeded()
        game.foley.quiet=true
        game.book=Scrapbook()
        game.book.enter(3);game.book.opened=true
        game.view.frame=CGRect(x:0,y:0,width:390,height:790)
        game.view.setNeedsLayout();game.view.layoutIfNeeded()
        game.rebuild()
        let id=try XCTUnwrap(game.book.waiting.first)
        let loose=try XCTUnwrap(game.loose[id])
        let origin=game.trayContent.convert(loose.center,to:game.view)
        game.start(id,origin)
        let held=try XCTUnwrap(game.grabbed)
        XCTAssertNil(held.cap)
        XCTAssertTrue(held.image === loose.image)
        XCTAssertEqual(held.bounds.width,game.target(id).width,accuracy:0.001)
        XCTAssertEqual(held.frame.width,loose.convert(loose.bounds,to:game.view).width,accuracy:0.001)
        XCTAssertTrue(loose.isHidden)
        game.move(origin.offset(0,-14))
        let pull=game.peelProgress
        XCTAssertGreaterThan(pull,0)
        XCTAssertLessThan(pull,1)
        XCTAssertEqual(held.curled,!game.reduced && UIView.areAnimationsEnabled)
        game.move(origin.offset(0,-7))
        XCTAssertEqual(game.peelProgress,pull)
        game.putBack()
        XCTAssertFalse(held.curled)
        XCTAssertTrue(settle(game))
        game.start(id,origin)
        let next=try XCTUnwrap(game.grabbed)
        for distance:CGFloat in [14,7,74,10] {
            let touch=origin.offset(0,-distance)
            game.move(touch)
            XCTAssertLessThan(next.center.distance(touch),0.01)
            XCTAssertEqual(next.transform,.identity)
        }
        XCTAssertTrue(game.book.placed.isEmpty)
        XCTAssertFalse(next.curled)
        game.drop(origin)
        XCTAssertTrue(settle(game))
        XCTAssertTrue(game.book.placed.isEmpty)
        XCTAssertFalse(loose.isHidden)
        XCTAssertFalse(game.lock)
    }
    func testDragCancelAndFinishOnPhoneAndTablet(){
        let old=UserDefaults.standard.data(forKey:Scrapbook.key)
        let animations=UIView.areAnimationsEnabled
        UIView.setAnimationsEnabled(false)
        defer {
            UIView.setAnimationsEnabled(animations)
            UserDefaults.standard.set(old,forKey:Scrapbook.key)
        }
        let g=Game()
        g.loadViewIfNeeded()
        g.foley.quiet=true
        g.book=Scrapbook()
        g.book.opened=true
        for (i,frame) in [
            CGRect(x:0,y:0,width:375,height:650),
            CGRect(x:0,y:0,width:728,height:351),
            CGRect(x:0,y:0,width:772,height:990),
            CGRect(x:0,y:0,width:1110,height:760),
            CGRect(x:0,y:0,width:390,height:820),
            CGRect(x:0,y:0,width:780,height:350),
            CGRect(x:0,y:0,width:772,height:990),
            CGRect(x:0,y:0,width:1100,height:760),
            CGRect(x:0,y:0,width:390,height:844),
            CGRect(x:0,y:0,width:820,height:390)
        ].enumerated() {
            g.book.enter(i)
            g.view.frame=frame
            g.view.setNeedsLayout()
            g.view.layoutIfNeeded()
            g.rebuild()
            let rail=g.trayContent
            for _ in 0..<g.book.sheet.places.count {
                guard let id=g.book.waiting.first,let item=g.loose[id] else {return XCTFail("missing piece")}
                let touch=rail.convert(item.center,to:g.view)
                let rect=g.target(id)
                let originalOffset=g.zoom.contentOffset
                let originalScale=g.zoom.zoomScale
                let hand=g.book.currentHand
                for member in g.book.waiting {
                    XCTAssertTrue(g.pageFrame.insetBy(dx:-0.01,dy:-0.01).contains(g.target(member)))
                }
                XCTAssertTrue(g.pageFrame.insetBy(dx:-0.01,dy:-0.01).contains(rect))
                XCTAssertEqual(Set(g.loose.keys),Set(g.book.waiting))
                g.start(id,touch)
                g.move(touch.offset(-8,-11))
                g.putBack()
                guard settle(g) else {return XCTFail("return did not finish")}
                XCTAssertFalse(item.isHidden)
                XCTAssertFalse(g.book.placed.contains(id))
                g.start(id,touch)
                let destination=CGPoint(x:rect.midX,y:rect.midY+g.liftDistance)
                g.move(destination)
                g.drop(destination)
                guard settle(g) else {return XCTFail("landing did not finish")}
                checkSheet(g)
                if !g.book.complete {XCTAssertEqual(g.zoom.zoomScale,originalScale,accuracy:0.001)}
                if g.book.currentHand==hand {XCTAssertEqual(g.zoom.contentOffset,originalOffset)}
                XCTAssertTrue(g.book.placed.contains(id))
                XCTAssertTrue(g.stuck[id] != nil)
                XCTAssertTrue(g.slots[id]?.isHidden==true)
                XCTAssertNil(g.grabbed)
                XCTAssertFalse(g.lock)
            }
            XCTAssertTrue(g.book.complete)
            XCTAssertEqual(g.book.placed,Scrapbook.restore().placed)
            XCTAssertTrue(g.loose.isEmpty)
            g.restartSheet();checkSheet(g)
            XCTAssertTrue(g.stuck.isEmpty)
            XCTAssertTrue(g.book.ribbons.contains(i))
        }
    }
}

extension TableTests {
    func testParkJoinCarrySaveAndPlace() throws {
        let backup=UserDefaults.standard.data(forKey:Scrapbook.key)
        let animations=UIView.areAnimationsEnabled
        UIView.setAnimationsEnabled(false)
        defer {
            UIView.setAnimationsEnabled(animations)
            UserDefaults.standard.set(backup,forKey:Scrapbook.key)
        }
        let g=Game()
        g.loadViewIfNeeded();g.foley.quiet=true
        let phone=CGRect(x:0,y:0,width:390,height:820)
        func layout(_ frame:CGRect) {
            g.view.frame=frame;g.view.setNeedsLayout();g.view.layoutIfNeeded();g.rebuild()
        }
        func drag(_ id:Int,_ dx:CGFloat,_ dy:CGFloat) throws {
            let tile=try XCTUnwrap(g.sourcePiece(id))
            let start=tile.convert(CGPoint(x:tile.bounds.midX,y:tile.bounds.midY),to:g.view)
            let r=g.target(id)
            g.start(id,start)
            let end=CGPoint(x:r.midX+dx,y:r.midY+dy+g.liftDistance)
            g.move(end);g.drop(end)
            XCTAssertTrue(settle(g));checkSheet(g)
        }
        for first in [32,33] {
            let second=65-first
            g.book=Scrapbook();g.book.enter(4);g.book.opened=true
            layout(phone)
            XCTAssertEqual(Set(g.book.waiting),[32,33])
            try drag(first,48,180)
            XCTAssertEqual(Set(g.parked.keys),[first])
            try drag(second,48,180)
            XCTAssertEqual(Set(g.members(first)),[32,33])
            XCTAssertTrue(g.book.placed.isEmpty)
            XCTAssertTrue(g.loose.isEmpty)
            g.book=Scrapbook.restore();layout(CGRect(x:0,y:0,width:820,height:390))
            XCTAssertEqual(Set(g.members(second)),[32,33])
            XCTAssertEqual(g.parked.count,2)
            layout(phone)
            let tile=try XCTUnwrap(g.parked[first])
            let p=tile.convert(CGPoint(x:tile.bounds.midX,y:tile.bounds.midY),to:g.view)
            XCTAssertTrue(g.board.hitTest(g.board.convert(p,from:g.view),with:nil) is Pickup)
            let back=try XCTUnwrap(g.backingByPiece[first])
            XCTAssertTrue(g.backingByPiece[second] === back)
            XCTAssertNil(back.layer.shadowPath)
            XCTAssertEqual(back.layer.sublayers?.count,2)
            XCTAssertGreaterThan(back.layer.shadowOpacity,0)
            XCTAssertEqual(tile.layer.shadowOpacity,0)
            XCTAssertEqual(tile.thickness,0)
            g.start(first,p);g.move(p.offset(10,15))
            let touch=p.offset(72,75)
            g.move(touch)
            let raised=try XCTUnwrap(g.liftedBacking)
            let grip=touch.y-raised.frame.maxY
            let carried=try XCTUnwrap(g.grabbed)
            XCTAssertFalse(carried.curled)
            let neighbour=try XCTUnwrap(g.friends[second])
            let delta=carried.center.distance(neighbour.center)
            g.move(p.offset(4,6))
            XCTAssertEqual(p.y+6-raised.frame.maxY,grip,accuracy:0.01)
            XCTAssertEqual(delta,carried.center.distance(neighbour.center),accuracy:0.01)
            XCTAssertTrue(back.isHidden)
            XCTAssertNotNil(g.liftedBacking)
            XCTAssertEqual(g.grabbed?.layer.shadowOpacity,0)
            XCTAssertEqual(g.friends[second]?.thickness,0)
            g.putBack()
            XCTAssertNil(g.liftedBacking)
            XCTAssertFalse(back.isHidden)
            XCTAssertFalse(tile.isHidden);XCTAssertTrue(g.friends.isEmpty)
            try drag(first,26,115)
            XCTAssertEqual(g.members(second).count,2);XCTAssertTrue(g.stuck.isEmpty)
            g.zoom.setZoomScale(1.2,animated:false)
            try drag(second,0,0)
            XCTAssertEqual(g.book.placed,[32,33])
            XCTAssertTrue(g.backingByPiece.isEmpty)
            XCTAssertEqual(g.book.gilded,[32,33])
            XCTAssertEqual(g.book.bestLinks?[4],2)
            XCTAssertEqual(g.stuck.count,2);XCTAssertTrue(g.parked.isEmpty)
            XCTAssertEqual(g.loose.count,3)
            XCTAssertEqual(Scrapbook.restore().placed,[32,33])
            g.restartSheet()
            for face in g.loose.values {
                XCTAssertEqual(face.isGilded,g.book.gilded?.contains(face.id)==true)
            }
        }
    }
    func testRecallAndResetParkedPieces() throws {
        let backup=UserDefaults.standard.data(forKey:Scrapbook.key)
        defer {UserDefaults.standard.set(backup,forKey:Scrapbook.key)}
        let g=Game()
        g.loadViewIfNeeded();g.foley.quiet=true
        g.view.frame=CGRect(x:0,y:0,width:390,height:820)
        g.view.setNeedsLayout();g.view.layoutIfNeeded()
        g.book=Scrapbook();g.book.enter(4);g.book.opened=true
        let pair=FloatingGroup(ids:[32,33],x:0.5,y:0.6,wide:false)
        g.book.pearlPieces=[pair];g.rebuild()
        XCTAssertTrue(g.loose.isEmpty)
        g.hint()
        XCTAssertEqual(Set(g.members(32)),[32,33])
        XCTAssertEqual(g.parked.count,2)
        XCTAssertEqual(g.book.onTable.first?.x,pair.x)
        XCTAssertTrue(g.stuck.isEmpty)
        XCTAssertTrue(g.book.hintedPages?.contains(4)==true)
        XCTAssertFalse(g.stage.frame.intersects(g.rail.frame))
        g.recall([32,33]);checkSheet(g)
        XCTAssertEqual(g.loose.count,2)
        g.book.pearlPieces=[pair];g.book.enter(0);g.book.resetCurrent()
        g.book.enter(4);g.rebuild();XCTAssertEqual(g.parked.count,2)
        g.restartSheet();checkSheet(g)
        XCTAssertTrue(g.parked.isEmpty);XCTAssertTrue(g.stuck.isEmpty)
        XCTAssertEqual(Scrapbook.restore().pearlPieces?.count,0)
    }
    func testFinishedPaperHasNoRecessAndLiftingReopensOnlyOneCell() throws {
        let paper=ReleasePaper(frame:CGRect(x:0,y:0,width:320,height:320))
        let index=Sheet.pearl.rawValue
        var slots=[Int:Well]()
        for cut in DieBook.shared.sheets[index] {
            let well=Well(cut,field:paper.bounds,sheet:index,ink:.black)
            slots[cut.id]=well
            let loose=well.makePiece(well.frame)
            let fixed=well.makePiece(well.frame,seated:true)
            XCTAssertEqual(loose.frame,fixed.frame)
            XCTAssertEqual(well.bounds.width,well.die.bounds.width,accuracy:0.001)
            XCTAssertEqual(well.bounds.height,well.die.bounds.height,accuracy:0.001)
            XCTAssertEqual(well.artRect.width*well.bounds.width,well.artRect.height*well.bounds.height,accuracy:0.001)
            XCTAssertEqual(loose.printRect,fixed.printRect)
            XCTAssertTrue(loose.image === fixed.image)
            XCTAssertEqual(loose.printKey,fixed.printKey)
            well.isHidden=true
        }
        paper.showGroup([],slots:slots,outlines:false)
        XCTAssertTrue(paper.missing.isEmpty)
        let chest=try XCTUnwrap(slots[39])
        chest.isHidden=false
        paper.showGroup([39],slots:slots,outlines:true)
        let opening=chest.die.bounds.offsetBy(dx:chest.frame.minX,dy:chest.frame.minY)
        XCTAssertEqual(paper.missing.bounds.minX,opening.minX,accuracy:0.001)
        XCTAssertEqual(paper.missing.bounds.height,opening.height,accuracy:0.001)
        XCTAssertFalse(paper.missing.contains(try XCTUnwrap(slots[32]).center))
        chest.isHidden=true
        paper.showGroup([],slots:slots,outlines:false)
        XCTAssertTrue(paper.missing.isEmpty)
    }

    func testPortraitCardUsesOneContinuousField() throws {
        let g=Game()
        g.loadViewIfNeeded();g.foley.quiet=true
        g.view.frame=CGRect(x:0,y:0,width:390,height:810)
        g.view.setNeedsLayout();g.view.layoutIfNeeded()
        g.book=Scrapbook();g.book.enter(Sheet.pearl.rawValue);g.book.opened=true
        g.rebuild()
        let stage=g.board.bounds
        XCTAssertEqual(stage.width,stage.height,accuracy:0.001)
        let cells=g.slots.values.map{Footprint($0.die,in:$0.frame)}
        let covered=cells.reduce(CGFloat.zero){$0+$1.area}
        // Measure the sticker silhouettes in the printable area. The
        // previous metric included the painted cells and the outer margin.
        let field=try XCTUnwrap(g.slots[32]).printField
        XCTAssertGreaterThan(covered,field.width*field.height*0.84)
        XCTAssertLessThanOrEqual(covered,stage.width*stage.height)
        for (i,cell) in cells.enumerated() {
            for other in cells.prefix(i) {
                XCTAssertLessThan(cell.overlap(other),0.1)
            }
        }
        XCTAssertEqual(g.slots.count,12)
        XCTAssertEqual(Set(g.book.waiting),[32,33])
    }

    func testNoWhiteIntermission() throws {
        let g=Game()
        g.loadViewIfNeeded();g.foley.quiet=true
        g.view.frame=CGRect(x:0,y:0,width:390,height:810)
        g.view.setNeedsLayout();g.view.layoutIfNeeded()
        g.book=Scrapbook();g.book.enter(4);g.book.opened=true
        g.rebuild()
        let paper=try XCTUnwrap(g.board as? ReleasePaper)
        // Exercise the backing with no hand at all, including the final
        // landing. Sample a constant interior patch, away from the edge.
        for hand in [[32,33],[],[34,36,40]] {
            paper.showGroup(hand,slots:g.slots,outlines:false)
            let ctx=try XCTUnwrap(CGContext(data:nil,width:16,height:16,bitsPerComponent:8,
                bytesPerRow:64,space:CGColorSpaceCreateDeviceRGB(),
                bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue))
            ctx.translateBy(x:-paper.bounds.midX,y:-paper.bounds.midY)
            UIGraphicsPushContext(ctx)
            paper.draw(paper.bounds)
            UIGraphicsPopContext()
            let bytes=ctx.data!.assumingMemoryBound(to:UInt8.self)
            let total=(0..<256).reduce(0){$0+Int(bytes[$1*4+1])}
            XCTAssertGreaterThan(total/256,100)
            XCTAssertLessThan(total/256,225)
        }
    }
    func testLooseGroupsBelongToTheirSheet() throws {
        var book=Scrapbook()
        var keys=[Int]()
        for sheet in Sheet.allCases {
            book.enter(sheet.rawValue)
            XCTAssertTrue(book.onTable.isEmpty)
            let id=try XCTUnwrap(book.waiting.first)
            keys.append(id)
            book.onTable=[FloatingGroup(ids:[id],x:0.5,y:0.4,wide:false)]
        }
        let data=try JSONEncoder().encode(book)
        var restored=try JSONDecoder().decode(Scrapbook.self,from:data)
        for index in keys.indices {
            restored.enter(index)
            XCTAssertEqual(restored.onTable.first?.ids,[keys[index]])
            restored.resetCurrent()
            XCTAssertTrue(restored.onTable.isEmpty)
        }
    }
}

extension TableTests {
    func testOnlyFingerUpSeatsCloseDropsAndOldAlbumsUseCanonicalSlots() throws {
        let backup=UserDefaults.standard.data(forKey:Scrapbook.key)
        let animations=UIView.areAnimationsEnabled
        UIView.setAnimationsEnabled(false)
        defer {
            UIView.setAnimationsEnabled(animations)
            UserDefaults.standard.set(backup,forKey:Scrapbook.key)
        }
        let g=Game()
        g.loadViewIfNeeded();g.foley.quiet=true
        g.view.frame=CGRect(x:0,y:0,width:390,height:820)
        g.view.setNeedsLayout();g.view.layoutIfNeeded()
        g.book=Scrapbook();g.book.stickerDistance=0;g.book.enter(4);g.book.opened=true;g.rebuild()

        func home(_ id:Int)->CGPoint {
            let r=g.target(id)
            return CGPoint(x:r.midX,y:r.midY)
        }
        func position(_ id:Int) throws -> CGPoint {
            let v=try XCTUnwrap(g.sourcePiece(id) ?? g.stuck[id])
            return v.convert(CGPoint(x:v.bounds.midX,y:v.bounds.midY),to:g.view)
        }
        func drag(_ id:Int,_ end:CGPoint,returnsToDrawer:Bool=false) throws {
            let start=try position(id)
            g.start(id,start)
            g.move(end)
            let held=try XCTUnwrap(g.grabbed)
            XCTAssertLessThan(held.center.distance(end),0.01)
            g.drop(end)
            XCTAssertTrue(settle(g))
            let expected=returnsToDrawer ? start:(g.book.placed.contains(id) ? home(id):end)
            XCTAssertLessThan(try position(id).distance(expected),0.01)
        }

        // A short pull starting at the top of the pickup must reach the
        // finger on the first on-board sample, even before finger-up.
        let lip=CGPoint(x:try position(32).x,y:g.rail.frame.minY+1)
        let inside=CGPoint(x:lip.x,y:g.pageFrame.maxY-12)
        let before=try position(32)
        g.start(32,lip)
        g.move(inside)
        XCTAssertLessThan(try XCTUnwrap(g.grabbed).center.distance(before.offset(0,inside.y-lip.y)),0.01)
        XCTAssertFalse(try XCTUnwrap(g.grabbed).curled)
        g.putBack()
        XCTAssertTrue(settle(g))

        // Crossing a match does not latch it. The final touch wins.
        g.start(32,try position(32))
        g.move(home(32))
        let miss=home(32).offset(100,0)
        g.drop(miss)
        XCTAssertTrue(settle(g))
        XCTAssertTrue(g.book.placed.isEmpty)
        XCTAssertLessThan(try position(32).distance(miss),0.01)
        XCTAssertFalse(try XCTUnwrap(g.parked[32]).layer.sublayers?.contains{$0.name=="nearMiss"} == true)
        try drag(32,home(32).offset(24,16))
        XCTAssertEqual(g.book.placed,[32])
        // Inject a Build 30 save with stale displacements. A partially
        // solved board must resume at the current die, with its deal intact.
        let oldOrder=g.book.order, oldGroups=g.book.groups
        var json=try XCTUnwrap(JSONSerialization.jsonObject(with:JSONEncoder().encode(g.book)) as? [String:Any])
        json["seatOffsets"]=["4":["32":[0.018,-0.012]]]
        UserDefaults.standard.set(try JSONSerialization.data(withJSONObject:json),forKey:Scrapbook.key)
        g.book=Scrapbook.restore();g.rebuild()
        XCTAssertEqual(g.book.order,oldOrder)
        XCTAssertEqual(g.book.groups,oldGroups)
        XCTAssertEqual(g.book.waiting,[33])
        XCTAssertEqual(g.stuck[32]?.frame,g.slots[32]?.frame)
        try drag(33,home(33).offset(12,20))
        XCTAssertEqual(g.book.placed,[32,33])
        g.view.frame=CGRect(x:0,y:0,width:820,height:390)
        g.view.setNeedsLayout();g.view.layoutIfNeeded()
        for id in [32,33] {
            XCTAssertEqual(g.stuck[id]?.frame,g.slots[id]?.frame)
            XCTAssertEqual(g.stuck[id]?.transform,.identity)
        }
        g.view.frame=CGRect(x:0,y:0,width:390,height:820)
        g.view.setNeedsLayout();g.view.layoutIfNeeded()

        g.book=Scrapbook();g.book.stickerDistance=0;g.book.enter(4);g.book.opened=true;g.rebuild()
        let first=home(32).offset(20,155)
        try drag(32,first)
        try drag(33,first.offset(3,2))
        XCTAssertNil(g.loose[33])
        XCTAssertNotNil(g.parked[33])
        XCTAssertLessThan(try position(32).distance(first),0.01)
        XCTAssertEqual(g.members(32),[32])
        try drag(33,home(33).offset(30,155))
        XCTAssertEqual(g.members(33),[33])
        let second=home(33).offset(20.5,155)
        try drag(33,second)
        XCTAssertEqual(Set(g.members(33)),[32,33])
        XCTAssertLessThan(try position(32).distance(first),0.01)
        g.book=Scrapbook.restore();g.rebuild()
        XCTAssertLessThan(try position(33).distance(second),0.01)
        try drag(32,home(32).offset(22,15))
        XCTAssertEqual(g.book.placed,[32,33])
        XCTAssertLessThan(try position(33).distance(home(33)),0.01)
        g.book.resetCurrent()
        XCTAssertTrue(g.book.placed.isEmpty)
    }

    func testReleaseRadiusTracksVisibleWidth() {
        for size:CGFloat in [32,84,210] {
            let slot=CGRect(x:125-size/2,y:150-size/2,width:size,height:size)
            XCTAssertTrue(Scrapbook.fits(CGPoint(x:125+size*0.33,y:150),slot:slot))
            XCTAssertFalse(Scrapbook.fits(CGPoint(x:125+size*0.34,y:150),slot:slot))
        }
        XCTAssertFalse(Scrapbook.fits(.zero,slot:.zero))
    }
    func testContactUsesTheCutEvenAtZeroArea() {
        let line=UIBezierPath()
        line.move(to:.zero);line.addLine(to:CGPoint(x:100,y:0))
        line.addLine(to:CGPoint(x:0,y:100));line.close()
        let triangle=Footprint(line,in:line.bounds)
        func box(_ x:CGFloat,_ y:CGFloat)->Footprint {
            let r=CGRect(x:x,y:y,width:12,height:12)
            return Footprint(UIBezierPath(rect:r),in:r)
        }
        XCTAssertFalse(triangle.touches(box(72,72))) // only the bounding boxes overlap
        XCTAssertTrue(triangle.touches(box(50,50))) // a single point
        XCTAssertTrue(triangle.touches(box(45,45)))
        XCTAssertTrue(triangle.touches(box(10,10))) // full containment
        XCTAssertTrue(box(10,10).touches(triangle))
        XCTAssertTrue(box(10,10).touches(box(22,10)))
    }

    func testDirectMovementOnTrayAndOffCenterRegrip() throws {
        let backup=UserDefaults.standard.data(forKey:Scrapbook.key)
        let animations=UIView.areAnimationsEnabled
        UIView.setAnimationsEnabled(false)
        defer {
            UIView.setAnimationsEnabled(animations)
            UserDefaults.standard.set(backup,forKey:Scrapbook.key)
        }
        let g=Game()
        g.loadViewIfNeeded();g.foley.quiet=true
        g.view.frame=CGRect(x:0,y:0,width:390,height:820)
        g.view.setNeedsLayout();g.view.layoutIfNeeded()
        g.book=Scrapbook();g.book.enter(4);g.book.opened=true;g.rebuild()
        XCTAssertTrue(g.book.automaticDistance)
        let tile=try XCTUnwrap(g.loose[33])
        let target=g.target(33)
        let touch=CGPoint(x:target.midX,y:target.midY+115)
        g.start(33,g.trayContent.convert(tile.center,to:g.view))
        g.move(touch)
        let held=try XCTUnwrap(g.grabbed)
        XCTAssertEqual(touch.y,held.center.y,accuracy:0.01)
        let center=held.center
        g.drop(touch)
        XCTAssertTrue(settle(g))
        let parked=try XCTUnwrap(g.parked[33])
        XCTAssertLessThan(parked.convert(CGPoint(x:parked.bounds.midX,y:parked.bounds.midY),to:g.view).distance(center),0.01)
        let contact=center.offset(17,-12)
        g.start(33,contact)
        let copy=try XCTUnwrap(g.grabbed)
        XCTAssertLessThan(copy.center.distance(center),0.01)
        g.move(contact.offset(2,0))
        XCTAssertLessThan(copy.center.distance(center),4)
        let next=contact.offset(70,-40)
        g.move(next)
        XCTAssertEqual(next.y-copy.center.y,-12,accuracy:0.01)
        XCTAssertEqual(next.x-copy.center.x,17,accuracy:0.01)
        g.drop(CGPoint(x:target.midX+17,y:target.midY-12))
        XCTAssertTrue(settle(g))
        XCTAssertEqual(g.book.placed,[33])
    }

    func testWrongDropParksUntilExplicitTrayReturn() throws {
        let backup=UserDefaults.standard.data(forKey:Scrapbook.key)
        let animations=UIView.areAnimationsEnabled
        UIView.setAnimationsEnabled(false)
        defer {
            UIView.setAnimationsEnabled(animations)
            UserDefaults.standard.set(backup,forKey:Scrapbook.key)
        }
        let g=Game()
        g.loadViewIfNeeded();g.foley.quiet=true
        g.view.frame=CGRect(x:0,y:0,width:390,height:820)
        g.view.setNeedsLayout();g.view.layoutIfNeeded()
        g.book=Scrapbook();g.book.enter(4);g.book.opened=true;g.rebuild()
        let home=g.target(32)
        let center=CGPoint(x:home.midX,y:home.midY)
        XCTAssertEqual(g.book.stickerDistance,40)
        func drag(_ id:Int,_ end:CGPoint) throws {
            let tile=try XCTUnwrap(g.sourcePiece(id))
            let start=tile.convert(CGPoint(x:tile.bounds.midX,y:tile.bounds.midY),to:g.view)
            g.start(id,start)
            let finger=end.offset(0,g.liftDistance)
            g.move(finger)
            XCTAssertLessThan(try XCTUnwrap(g.grabbed).center.distance(end),0.01)
            g.drop(finger)
            XCTAssertTrue(settle(g))
        }
        try drag(32,center.offset(home.width*0.31,0))
        XCTAssertEqual(g.book.placed,[32])
        XCTAssertEqual(g.stuck[32]?.frame,g.slots[32]?.frame)
        let current=g.target(32)
        let wrong=CGPoint(x:current.midX,y:current.midY)
        try drag(33,wrong)
        let parked=try XCTUnwrap(g.parked[33])
        let at=parked.convert(CGPoint(x:parked.bounds.midX,y:parked.bounds.midY),to:g.view)
        XCTAssertLessThan(at.distance(wrong),0.01)
        XCTAssertNil(g.loose[33])
        XCTAssertEqual(g.book.placed,[32])
        XCTAssertEqual(Scrapbook.restore().onTable.first?.ids,[33])
        g.book.stickerDistance=80
        g.book.generousSnap=true
        try drag(33,CGPoint(x:g.rail.frame.midX,y:g.rail.frame.midY))
        XCTAssertTrue(g.parked.isEmpty)
        XCTAssertNotNil(g.loose[33])
        let restored=Scrapbook.restore()
        XCTAssertEqual(restored.stickerDistance,80)
        XCTAssertTrue(restored.generousSnap==true)
        XCTAssertTrue(restored.onTable.isEmpty)
    }
    func testMenuAndCommonTrayScale() throws {
        let game=Game()
        game.loadViewIfNeeded();game.foley.quiet=true
        game.view.frame=CGRect(x:0,y:0,width:390,height:820)
        game.view.setNeedsLayout();game.view.layoutIfNeeded()
        game.book=Scrapbook();game.book.ribbons=[4,8];game.book.enter(7);game.book.opened=true
        game.isAlbum=true;game.rebuild()
        let controls=game.view.subviews.compactMap{$0 as? UIButton}
        let menu=try XCTUnwrap(controls.first{$0.accessibilityLabel=="Menu"}?.menu)
        XCTAssertTrue(menu.children.contains{$0.title=="Settings"})
        XCTAssertTrue(controls.contains{$0.accessibilityLabel=="Menu"})
        game.isAlbum=false;game.rebuild()
        XCTAssertEqual(game.toolsBar.subviews.compactMap{$0 as? UIButton}.count,2)
        let ratios=try game.loose.values.map { tile -> CGFloat in
            let slot=try XCTUnwrap(game.slots[tile.id])
            XCTAssertEqual(tile.artID,game.book.art(tile.id))
            return tile.bounds.width/slot.bounds.width
        }
        XCTAssertGreaterThan(ratios.count,1)
        XCTAssertEqual(try XCTUnwrap(ratios.min()),try XCTUnwrap(ratios.max()),accuracy:0.0001)
    }
    func testAlbumControlsPersistAndTapPlacementIgnoresDistance() throws {
        let backup=UserDefaults.standard.data(forKey:Scrapbook.key)
        defer {UserDefaults.standard.set(backup,forKey:Scrapbook.key)}
        let g=Game()
        g.loadViewIfNeeded();g.foley.quiet=true
        g.view.frame=CGRect(x:0,y:0,width:390,height:820)
        g.view.setNeedsLayout();g.view.layoutIfNeeded()
        g.book=Scrapbook();g.book.enter(4);g.book.opened=true;g.rebuild()
        let settings=PlacementSettings()
        settings.game=g;settings.loadViewIfNeeded()
        func controls(_ v:UIView)->[UIControl] {
            if let c=v as? UIControl {return [c]}
            return v.subviews.flatMap{controls($0)}
        }
        let all=controls(settings.view)
        XCTAssertTrue(all.compactMap{$0 as? UISlider}.isEmpty)
        XCTAssertFalse(all.contains{$0.accessibilityLabel=="Sticker outlines"})
        let generous=try XCTUnwrap(all.first{$0.accessibilityLabel=="Generous Snap"} as? UISwitch)
        XCTAssertFalse(generous.isOn)
        generous.isOn=true;generous.sendActions(for:.valueChanged)
        let saved=Scrapbook.restore()
        XCTAssertEqual(saved.generousSnap,true)
        let tile=try XCTUnwrap(g.loose[32])
        let target=g.target(32)
        let p=CGPoint(x:target.midX,y:target.midY)
        g.start(32,g.trayContent.convert(tile.center,to:g.view),direct:true)
        g.move(p)
        XCTAssertEqual(g.grabbed?.center,p)
        g.drop(p)
        XCTAssertTrue(settle(g))
        XCTAssertEqual(g.book.placed,[32])
        XCTAssertTrue(Scrapbook.restore().automaticDistance)
    }

    func testInteriorHolesRemainEmptyForBothTouchAndDrop() {
        let box=CGRect(x:0,y:0,width:100,height:100)
        let path=UIBezierPath(rect:box)
        path.append(UIBezierPath(rect:box.insetBy(dx:25,dy:25)))
        let cut=Footprint(path,in:box)
        let other=box.insetBy(dx:30,dy:30)
        let island=Footprint(UIBezierPath(rect:other),in:other)
        XCTAssertEqual(cut.area,7500,accuracy:0.01)
        XCTAssertFalse(cut.touches(island))
        XCTAssertEqual(cut.overlap(island),0)
    }

    func testDieOverlapCountsOnlyPaintableArea() {
        let box=CGRect(x:0,y:0,width:100,height:100)
        let edge=UIBezierPath(rect:box)
        let fixed=Footprint(edge,in:box)
        let moved=Footprint(edge,in:box.offsetBy(dx:65,dy:0))
        XCTAssertEqual(moved.overlap(fixed)/moved.area,0.35,accuracy:0.0001)
        let triangle=UIBezierPath()
        triangle.move(to:.zero);triangle.addLine(to:CGPoint(x:100,y:0))
        triangle.addLine(to:CGPoint(x:0,y:100));triangle.close()
        let cut=Footprint(triangle,in:box)
        XCTAssertEqual(cut.overlap(moved)/cut.area,0.1225,accuracy:0.001)
        let far=CGPoint(x:115,y:50)
        XCTAssertFalse(Scrapbook.fits(far,slot:box,overlap:0.35))
        XCTAssertFalse(Scrapbook.fits(far,slot:box,overlap:0.349))
        XCTAssertTrue(Scrapbook.fits(CGPoint(x:95,y:50),slot:box,generous:true))
        XCTAssertFalse(Scrapbook.fits(CGPoint(x:96,y:50),slot:box,generous:true))
    }
    func testShellChallengeResumesIndependentlyOfPearlParade() throws {
        let backup=UserDefaults.standard.data(forKey:Scrapbook.key)
        defer {UserDefaults.standard.set(backup,forKey:Scrapbook.key)}
        var b=Scrapbook()
        b.enter(Sheet.pearl.rawValue)
        b.opened=true
        b.filled[b.page]=[32]
        b.onTable=[FloatingGroup(ids:[33],x:0.4,y:0.5,wide:false)]
        b.ribbons=[5]
        b.enter(Scrapbook.shellPage)
        XCTAssertFalse(b.isShell)
        b.ribbons.insert(Sheet.treats.rawValue)
        b.enter(Scrapbook.shellPage)
        XCTAssertTrue(b.isShell)
        XCTAssertTrue(b.onTable.isEmpty)
        let first=Set(b.waiting)
        XCTAssertEqual(first,[35,32,33,37])
        b.onTable=[FloatingGroup(ids:[32,35],x:0.5,y:0.5,wide:false)]
        b.save()
        let g=Game()
        g.loadViewIfNeeded();g.foley.quiet=true
        g.book=Scrapbook.restore()
        XCTAssertTrue(g.book.isShell)
        XCTAssertEqual(DeckScene(page:g.book.page), .remix)
        XCTAssertEqual(DeckScene(page:Sheet.pearl.rawValue), .pearl)
        for size in [CGSize(width:390,height:820),CGSize(width:820,height:390)] {
            g.view.frame=CGRect(origin:.zero,size:size)
            g.view.setNeedsLayout();g.view.layoutIfNeeded();g.rebuild()
            checkSheet(g)
            XCTAssertEqual(Set(g.members(32)),[32,35])
        }
        g.book.resetCurrent()
        XCTAssertNotEqual(Set(g.book.waiting),first)
        XCTAssertTrue(g.book.onTable.isEmpty)
        let slot=CGRect(x:0,y:0,width:64,height:64)
        for _ in 0..<12 {
            let id=try XCTUnwrap(g.book.waiting.first)
            XCTAssertTrue(g.book.choose(id,center:CGPoint(x:35,y:40),slot:slot))
        }
        XCTAssertTrue(g.book.complete)
        XCTAssertEqual(g.book.stars,2)
        g.book.enter(Sheet.pearl.rawValue)
        XCTAssertEqual(g.book.placed,[32])
        XCTAssertEqual(g.book.onTable.first?.ids,[33])
        XCTAssertNil(g.book.score)
    }
}

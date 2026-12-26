import XCTest
import UIKit
@testable import Sugarwing

final class MotionTests: XCTestCase {
    func testSmallDeckMilestones() {
        XCTAssertEqual(DeckScene(page:Sheet.pearl.rawValue), .pearl)
        XCTAssertEqual(DeckScene(page:Scrapbook.shellPage), .remix)
        XCTAssertEqual(DeckScene(page:Sheet.berry.rawValue), .express)
        XCTAssertEqual(DeckScene(page:Sheet.star.rawValue), .camp)
        XCTAssertEqual(DeckScene(page:Sheet.treats.rawValue), .tea)
        XCTAssertEqual(DeckScene(page:Sheet.invitations.rawValue), .invitations)
        for count in 1...12 {
            for size in 1...min(6,count) {
                XCTAssertEqual(DeckMotion.crossesTenth(placed:count,landing:size),
                               count-size < 10 && count >= 10)
            }
        }
    }

    @MainActor func testSmallDeckMotionDisabled() throws {
        for theme in [DeckScene.camp, .express, .pearl, .tea, .invitations] {
            for wide in [false,true] {
                let paper = ReleasePaper(frame:CGRect(x:0,y:0,width:wide ? 488:320,height:320))
                let printLayer = LinerPrint(theme,paper:paper)
                let ink = try XCTUnwrap(paper.layer.sublayers?.last)
                let parts = try XCTUnwrap(ink.sublayers)
                XCTAssertFalse(parts.isEmpty)
                printLayer.expose(UIBezierPath(rect:paper.bounds))
                let runner = UIImageView(image:theme.image("runner"))
                let seat = CGRect(x:30,y:60,width:90,height:96)
                UIView.performWithoutAnimation {
                    printLayer.play()
                    DeckMotion.land(theme,on:paper,at:seat,placed:11,landing:2)
                    theme.arrive(runner)
                }
                XCTAssertTrue(parts.allSatisfy { $0.opacity == 0 && $0.animation(forKey:"deal") == nil })
                XCTAssertEqual(paper.layer.sublayers?.count,1)
                XCTAssertTrue((runner.layer.animationKeys() ?? []).isEmpty)
                printLayer.expose(UIBezierPath())
                XCTAssertTrue(ink.isHidden)
            }
        }
    }

    func testPartyParadeLandings() {
        XCTAssertEqual(DeckScene(page:Sheet.party.rawValue), .party)
        for count in 1...32 {
            for size in 1...min(6,count) {
                let crossed = [10,20,30].contains { count-size < $0 && $0 <= count }
                XCTAssertEqual(PartyParade.crossesTenth(placed:count,landing:size), crossed)
            }
        }
    }

    func testFairyBallMilestoneHandlesJoinedLandings() {
        XCTAssertEqual(DeckScene(page:Sheet.ballroom.rawValue), .ball)
        XCTAssertTrue(FairyBall.crossesTenth(placed:10,landing:1))
        XCTAssertTrue(FairyBall.crossesTenth(placed:11,landing:3))
        XCTAssertFalse(FairyBall.crossesTenth(placed:9,landing:4))
        XCTAssertFalse(FairyBall.crossesTenth(placed:13,landing:3))
    }
    func testLongPanHasTimeToGlide(){
        let field=CGRect(x:6,y:95,width:378,height:510)
        let a=SheetCamera.Pose(scale:1,offset:.zero)
        let b=SheetCamera.Pose(scale:2.25,offset:CGPoint(x:860,y:997))
        let move=SheetCamera.Move(from:a,to:b,field:field)
        XCTAssertEqual(move.duration,0.9,accuracy:0.001)
    }
    func testEachDealFitsAboveTheTray() {
        for wide in [false,true] {
            let field = wide ? CGRect(x:48,y:53,width:628,height:302) :
                               CGRect(x:6,y:107,width:378,height:534)
            let board = wide ? CGRect(x:0,y:0,width:384,height:252) :
                               CGRect(x:0,y:0,width:372,height:372)
            let screen = wide ? CGFloat(844) : CGFloat(390)
            let camera = SheetCamera(field:field, sheet:board.size, header:44, screenWidth:screen)
            for page in Sheet.allCases.map(\.rawValue) + [Scrapbook.shellPage] {
                let sheet=Sheet(rawValue:page) ?? .pearl
                let index=PrintFit.layout(page:page,wide:wide)
                let frames=PrintFit.lines[index].mapValues {
                    DieBook.path($0.die[0],in:board.insetBy(dx:6,dy:6),wide:wide,stage:true).bounds
                }
                let deals=page==Scrapbook.shellPage ? Scrapbook.shellDeals:sheet.deals
                for deal in deals {
                    // Tray order is shuffled, so every member can lead its hand.
                    for id in deal.joined() {
                        guard let seat=frames[id] else { return XCTFail("missing seat \(id)") }
                        let label = "page \(page), wide \(wide), seat \(id)"
                        let next = camera.frame(seat)
                        let visibleSeat = seat.applying(CGAffineTransform(scaleX:next.scale,y:next.scale))
                            .offsetBy(dx:-next.offset.x,dy:-next.offset.y)
                        XCTAssertTrue(field.insetBy(dx:-0.01,dy:-0.01).contains(visibleSeat), label)
                        XCTAssertEqual(visibleSeat.midX, field.midX, accuracy:0.01, label)
                        XCTAssertEqual(visibleSeat.midY, field.midY, accuracy:0.01, label)

                        // Only geometry or the zoom limit can justify backing off.
                        let limit = min(field.width / seat.width, field.height / seat.height, 8)
                        let floor = field.width / (0.65 * board.width)
                        let fraction = camera.visibleSheetFraction(next)
                        if limit < floor {
                            XCTAssertEqual(next.scale, limit, accuracy:0.00001, label)
                        } else {
                            XCTAssertLessThanOrEqual(fraction, 0.650001, label)
                        }
                        let targetShare = max(0.415, seat.width * floor / screen)
                        let maxShare = seat.width * limit / screen
                        XCTAssertEqual(visibleSeat.width / screen, min(targetShare, maxShare),
                                       accuracy:0.00001, label)
                    }
                }
            }
        }
    }

    func testWholeHandFitsAtOneScaleForTheDeal() {
        for wide in [false,true] {
            let screen=CGRect(x:0,y:0,width:wide ? 844:390,height:wide ? 390:844)
            let safe=wide ? CGRect(x:47,y:5,width:750,height:359):CGRect(x:0,y:52,width:390,height:753)
            for page in Sheet.allCases.map(\.rawValue) + [Scrapbook.shellPage] {
                let sheet=Sheet(rawValue:page) ?? .pearl
                let layout=PlayLayout(screen:screen,safe:safe,wide:wide,mirror:false,honey:sheet == .honey)
                // An inset based on the width on both axes used to crop
                // fitted pigment against the shorter landscape cuts.
                XCTAssertEqual(layout.field.width/(wide ? 976:640),layout.field.height/640,accuracy:1e-8)
                let field=layout.viewport
                let camera=SheetCamera(field:field,sheet:layout.paper,header:layout.header,screenWidth:screen.width)
                let index=PrintFit.layout(page:page,wide:wide)
                let seats=PrintFit.lines[index].mapValues { cell in
                    cell.die.reduce(CGRect.null) {
                        $0.union(DieBook.path($1,in:layout.field,wide:wide,stage:true).bounds)
                    }
                }
                let widths=seats.values.map { $0.width }.sorted()
                let deals=page==Scrapbook.shellPage ? Scrapbook.shellDeals:sheet.deals
                for deal in deals {
                    let regions=deal.map { group in group.reduce(CGRect.null) { $0.union(seats[$1]!) } }
                    let width=widths[widths.count/2]
                    let zoom=camera.frame(hand:regions[0],deal:regions,typicalWidth:width).scale
                    let limit=regions.reduce(CGFloat(8)) {
                        min($0,(field.width-2)/$1.width,(field.height-2)/$1.height)
                    }
                    let preferred=max(screen.width*0.415/width,field.width/(layout.paper.width*0.65))
                    XCTAssertEqual(zoom,min(limit,preferred),accuracy:0.00001)
                    for (group,region) in zip(deal,regions) {
                        let pose=camera.frame(hand:region,deal:regions,typicalWidth:width)
                        XCTAssertEqual(pose.scale,zoom)
                        for id in group {
                            let seat=seats[id]!.applying(CGAffineTransform(scaleX:zoom,y:zoom))
                                .offsetBy(dx:-pose.offset.x,dy:-pose.offset.y)
                            XCTAssertTrue(field.insetBy(dx:0.99,dy:0.99).contains(seat))
                        }
                    }
                }
            }
        }
    }

    func testDealGlideStartsAtRestAndKeepsItsScale() {
        let field=CGRect(x:0,y:90,width:390,height:580)
        let a=SheetCamera.Pose(scale:1.5,offset:.zero)
        let b=SheetCamera.Pose(scale:1.5,offset:CGPoint(x:320,y:-160))
        let move=SheetCamera.Move(from:a,to:b,field:field,curve:.hand)
        XCTAssertEqual(move.duration,1)
        XCTAssertEqual(move.sample(0.25).offset.x,20,accuracy:0.001)
        XCTAssertEqual(move.sample(0.5).offset.x,160,accuracy:0.001)
        XCTAssertEqual(move.sample(0.75).offset.x,300,accuracy:0.001)
        for hz in [30,60,120] {
            var clock=SheetCamera.GlideClock()
            var previous=a
            for i in 0...hz {
                let t=clock.advance(to:51.2+Double(i)/Double(hz))
                let pose=move.sample(t)
                XCTAssertEqual(pose.scale,a.scale)
                XCTAssertLessThanOrEqual(pose.offset.distance(previous.offset),a.offset.distance(b.offset)*3/CGFloat(hz))
                previous=pose
            }
            XCTAssertEqual(previous.offset.x,b.offset.x,accuracy:0.001)
        }
        var clock=SheetCamera.GlideClock()
        XCTAssertEqual(clock.advance(to:12.4),0)
        XCTAssertLessThanOrEqual(clock.advance(to:12.7),1.0/30)
    }

    func testTrayFollowsHandGlide() {
        XCTAssertEqual(SheetCamera.TrayReveal(time:0).opacity,1)
        XCTAssertEqual(SheetCamera.TrayReveal(time:0.5).opacity,0)
        let arrival=SheetCamera.TrayReveal(time:0.96)
        XCTAssertEqual(arrival.opacity,1,accuracy:0.0001)
        XCTAssertEqual(arrival.remaining(0),1)
        let cascade=SheetCamera.TrayReveal(time:1.07)
        XCTAssertEqual(cascade.remaining(0),0.125,accuracy:0.0001)
        XCTAssertEqual(cascade.remaining(3),1)
        XCTAssertEqual(SheetCamera.TrayReveal(time:1.41).remaining(5),0)
    }

    func testWideSeatCanForceTheCameraBelowTheZoomFloor() {
        let field = CGRect(x:50,y:60,width:300,height:400)
        let camera = SheetCamera(field:field,sheet:CGSize(width:400,height:400),header:40)
        let seat = CGRect(x:10,y:90,width:350,height:100)
        let pose = camera.frame(seat)
        XCTAssertEqual(seat.minX * pose.scale - pose.offset.x, field.minX, accuracy:0.01)
        XCTAssertEqual(seat.maxX * pose.scale - pose.offset.x, field.maxX, accuracy:0.01)
    }

    func testPickupUsesOneContinuousScaleAtEveryRefreshRate() {
        for hz in [60,120] {
            for start:CGFloat in [0.28,0.6,1,1.15] {
                var last=start
                for tick in 0...hz {
                    let t=Double(tick)/Double(hz)
                    let size=Grip.carryScale(from:start,elapsed:t)
                    XCTAssertLessThanOrEqual(abs(size-last),abs(1-start)*5/CGFloat(hz)+0.0001)
                    XCTAssertLessThanOrEqual(abs(1-size),abs(1-last)+0.0001)
                    if t>=0.30 {XCTAssertEqual(size,1,accuracy:0.0001)}
                    last=size
                }
            }
        }
    }
    func testAdhesionRetainsPeelProgress() {
        let partial=Grip.peel(distance:20,reach:50,previous:0)
        XCTAssertLessThan(partial,0.4)
        XCTAssertEqual(Grip.peel(distance:9,reach:50,previous:partial),partial)
        XCTAssertEqual(Grip.peel(distance:120,reach:50,previous:partial),1)
    }

    func testShortPeelIsFreeBeforeReachingTheBoard() {
        let field=CGRect(x:65,y:65,width:310,height:410)
        for (start, end) in [(CGPoint(x:160,y:489), CGPoint(x:162,y:474)),
                             (CGPoint(x:51,y:210), CGPoint(x:66,y:210)),
                             (CGPoint(x:389,y:150), CGPoint(x:374,y:150))] {
            let reach=Grip.reach(from:start,field:field,width:110)
            XCTAssertEqual(reach,14,accuracy:0.001)
            XCTAssertEqual(Grip.peel(distance:start.distance(end),reach:reach,previous:0),1)
        }
    }

    func testSpreadHandDoesNotZoomOutToTheWholeSheet() {
        let field=CGRect(x:6,y:88,width:378,height:530)
        let camera=SheetCamera(field:field,sheet:CGSize(width:372,height:372),header:60,screenWidth:390)
        let current=camera.frame(CGRect(x:18,y:22,width:86,height:90))
        XCTAssertLessThanOrEqual(camera.visibleSheetFraction(current),0.65)
        XCTAssertGreaterThan(current.scale,1.6)
        let visible=CGRect(x:18,y:22,width:86,height:90)
            .applying(CGAffineTransform(scaleX:current.scale,y:current.scale))
            .offsetBy(dx:-current.offset.x,dy:-current.offset.y)
        XCTAssertTrue(field.insetBy(dx:-0.01,dy:-0.01).contains(visible))
    }

    func testHandFramingCentresTheCurrentSeat() {
        let field=CGRect(x:6,y:88,width:378,height:530)
        let camera=SheetCamera(field:field,sheet:CGSize(width:370,height:470),header:50,screenWidth:390)
        let seat=CGRect(x:126,y:184,width:86,height:90)
        let next=camera.frame(seat)
        let visible=seat.applying(CGAffineTransform(scaleX:next.scale,y:next.scale))
            .offsetBy(dx:-next.offset.x,dy:-next.offset.y)
        XCTAssertEqual(visible.midX,field.midX,accuracy:0.05)
        XCTAssertEqual(visible.midY,field.midY,accuracy:0.05)
        XCTAssertGreaterThan(next.scale,1.5)
        XCTAssertTrue(field.insetBy(dx:-0.01,dy:-0.01).contains(visible))
        XCTAssertLessThanOrEqual(camera.visibleSheetFraction(next),0.65)
    }

    func testWorkingZoomKeepsADieNearFortyPercentOfTheScreen() {
        let field=CGRect(x:6,y:107,width:378,height:534)
        let camera=SheetCamera(field:field,sheet:CGSize(width:372,height:372),header:44,screenWidth:390)
        let seat=CGRect(x:140,y:150,width:78,height:82)
        let pose=camera.frame(seat)
        let dieShare=seat.width*pose.scale/390
        XCTAssertGreaterThanOrEqual(dieShare,0.38)
        XCTAssertLessThanOrEqual(dieShare,0.45)
        XCTAssertLessThanOrEqual(camera.visibleSheetFraction(pose),0.65)
    }

    func testOpeningPieceIsCloserThanTheWholeSheet() {
        let field=CGRect(x:6,y:107,width:378,height:534)
        let camera=SheetCamera(field:field,sheet:CGSize(width:372,height:372),header:44,screenWidth:390)
        let overview=camera.overview(completed:false)
        let piece=camera.frame(CGRect(x:40,y:36,width:82,height:88))
        XCTAssertGreaterThan(piece.scale,overview.scale)
        XCTAssertGreaterThan(piece.scale,1.2)
        XCTAssertLessThanOrEqual(camera.visibleSheetFraction(piece),0.65)
    }

    func testZoomKeepsSharedAnchorStillBetweenEndpoints() {
        let field=CGRect(x:6,y:88,width:378,height:530)
        let a=SheetCamera.Pose(scale:1,offset:CGPoint(x:20,y:30))
        let b=SheetCamera.Pose(scale:2,offset:CGPoint(x:140,y:230))
        let move=SheetCamera.Move(from:a,to:b,field:field)
        for frame in 0...60 {
            let pose=move.sample(CGFloat(frame)/60)
            XCTAssertEqual(120*pose.scale-pose.offset.x,100,accuracy:0.0001)
            XCTAssertEqual(200*pose.scale-pose.offset.y,170,accuracy:0.0001)
        }
    }

    func testCameraCanBeInterruptedAndRetargeted() {
        let field = CGRect(x:6,y:95,width:378,height:510)
        let a = SheetCamera.Pose(scale:1,offset:CGPoint(x:-10,y:-44))
        let b = SheetCamera.Pose(scale:2.1,offset:CGPoint(x:241,y:311))
        let move = SheetCamera.Move(from:a,to:b,field:field)
        let halfway = move.sample(0.5)
        let back = SheetCamera.Move(from:halfway,to:a,field:field)
        XCTAssertEqual(back.sample(0).offset,halfway.offset)
        XCTAssertEqual(back.sample(1).offset,a.offset)
        XCTAssertLessThan(back.duration,move.duration)
        var last = a
        for i in 1...120 {
            let current = move.sample(CGFloat(i)/120)
            XCTAssertGreaterThanOrEqual(current.scale,last.scale)
            XCTAssertLessThanOrEqual(current.scale,b.scale)
            XCTAssertGreaterThanOrEqual(current.center(in:field).x,last.center(in:field).x)
            last = current
        }
        XCTAssertEqual(last.offset,b.offset)
    }

    func testRibbonRelaxesAtRestAndReleasesMonotonically() {
        for hz in [30,60,120] {
            var ribbon = RibbonMotion()
            let dt = 1/CGFloat(hz)
            for i in 1...hz {
                let target = CGFloat(i)/CGFloat(hz)*0.61
                let old = ribbon.fraction
                _ = ribbon.step(to:target,lift:0.13,elapsed:dt)
                XCTAssertGreaterThanOrEqual(ribbon.fraction,old)
                XCTAssertLessThanOrEqual(ribbon.fraction,target)
            }
            XCTAssertGreaterThan(ribbon.force,0.15)
            for _ in 0..<hz { _ = ribbon.step(to:0.61,lift:0,elapsed:dt) }
            XCTAssertEqual(ribbon.fraction,0.61,accuracy:0.0001)
            XCTAssertEqual(ribbon.force,0)
            XCTAssertEqual(ribbon.lift,0)
            _ = ribbon.step(to:0.99,lift:0.1,elapsed:dt)
            var last = ribbon.fraction
            for i in 1...hz {
                let next = ribbon.finish(at:CGFloat(i)/CGFloat(hz),duration:0.24)
                XCTAssertGreaterThanOrEqual(next,last)
                XCTAssertLessThanOrEqual(next,1)
                last = next
            }
            XCTAssertEqual(last,1)
        }
    }

    func testSparsePullStillMovesBetweenSamples() {
        var ribbon = RibbonMotion()
        for i in 0..<60 {
            let old = ribbon.fraction
            let finger = CGFloat(i/6 + 1)*0.08
            _ = ribbon.step(to:finger,lift:0.12,elapsed:1/120)
            XCTAssertGreaterThan(ribbon.fraction-old,0.0005)
            XCTAssertLessThanOrEqual(ribbon.fraction,finger)
        }
        XCTAssertGreaterThan(ribbon.finish(at:1,duration:0.2)-ribbon.finish(at:0.98,duration:0.2),0.001)
    }

    func testAssistanceIsMonotoneAndFinishesWithoutMoreFingerSamples() {
        var tear=Tear()
        tear.begin(.zero,width:300)
        tear.assist(from:0,elapsed:1.19)
        XCTAssertEqual(tear.fraction,0)
        tear.assist(from:0,elapsed:1.86)
        XCTAssertEqual(tear.fraction,0.5,accuracy:0.001)
        tear.pull(CGPoint(x:210,y:0),width:300)
        let faster=tear.fraction
        tear.assist(from:0,elapsed:2.0)
        XCTAssertEqual(tear.fraction,faster)
        tear.assist(from:0,elapsed:2.53)
        XCTAssertEqual(tear.fraction,1)
    }
    func testShortPullFinishesOverPaperWithoutASecondDrag(){
        XCTAssertEqual(Grip.shortPull(distance:5,elapsed:1),0)
        XCTAssertLessThan(Grip.shortPull(distance:26,elapsed:0.08),0.5)
        XCTAssertEqual(Grip.shortPull(distance:26,elapsed:0.18),1)
        XCTAssertEqual(Grip.shortPull(distance:30,elapsed:0.5),1)
    }
    func testVisualPeelAndEdgeClearance(){
        let frames=(1...6).map{Grip.bend(distanceProgress:1,elapsed:Double($0)/30)}
        XCTAssertGreaterThanOrEqual(frames.filter{$0>0 && $0<1}.count,4)
        XCTAssertEqual(frames.last,1)
        let screen=CGRect(x:0,y:0,width:390,height:844)
        let size=CGSize(width:100,height:120)
        for p in [CGPoint(x:-90,y:980),CGPoint(x:560,y:-5)] {
            let c=Grip.visibleCenter(p,size:size,screen:screen)
            let rect=CGRect(x:c.x-50,y:c.y-60,width:100,height:120)
            let visible=screen.intersection(rect)
            XCTAssertGreaterThanOrEqual(visible.width*visible.height,0.4*100*120)
        }
    }
    func testSoundBankLevelsAndLoop() throws {
        for track in ["Daytrip","PaperTrail","NightService","CloverWaltz","MidwaySwing","PearlGroove","RoseglassWaltz","SidewalkStrut","FireflyLake","OrchardLocal","TidalFanfare"] {
            let url=try XCTUnwrap(Bundle.main.url(forResource:track,withExtension:"wav",subdirectory:"Media"))
            let file=try Data(contentsOf:url)
            let rms=file.dropFirst(44).withUnsafeBytes{ bytes -> Double in
                let values=bytes.bindMemory(to:Int16.self)
                let energy=values.reduce(0.0){$0+Double($1)*Double($1)}
                return sqrt(energy/Double(values.count))/32767
            }
            XCTAssertEqual(20*log10(rms),-26,accuracy:0.1)
        }
        for cue in Foley.Cue.allCases {
            for index in 0..<Foley.variants(cue) {
                let samples=Foley.sound(cue,index)
                XCTAssertGreaterThan(samples.count,44)
                let peak=samples.dropFirst(44).withUnsafeBytes{ bytes in
                    bytes.bindMemory(to:Int16.self).reduce(0){max($0,abs(Int($1)))}
                }
                XCTAssertEqual(20*log10(Double(peak)/32767),cue == .celebrate ? -3:-6,accuracy:0.1)
            }
        }
    }

    func testInterruptedTearDoesNotOpenOnRegrip() {
        for reverse in [false,true] {
            let x: CGFloat = reverse ? 295:5
            let sign: CGFloat = reverse ? -1:1
            var tear = Tear()
            let p = CGPoint(x:x,y:50)
            tear.begin(p,width:300)
            tear.pull(p.offset(sign*110,-46),width:300)
            let part = tear.fraction
            tear.relax()
            tear.begin(p,width:300)
            tear.pull(p.offset(-sign*18,0),width:300)
            XCTAssertEqual(tear.fraction,part)
            XCTAssertFalse(tear.shouldFinish)
            tear.pull(p.offset(sign*105,0),width:300)
            XCTAssertTrue(tear.shouldFinish)
            XCTAssertEqual(tear.reverse,reverse)
        }
    }
}

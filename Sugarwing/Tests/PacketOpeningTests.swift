import XCTest
import UIKit
@testable import Sugarwing

@MainActor final class PacketOpeningTests:XCTestCase {
    func testSizeAndTaskTierAcrossTheShelf() {
        let designs=Scrapbook.ladder.map {PackDesign($0)}
        XCTAssertEqual(designs.map(\.sizeMark),["XS","XS","S","S","S","S","S","M","M","M","M"])
        XCTAssertEqual(designs.map(\.difficulty),["Very Easy","Easy","Easy","Easy","Easy","Easy","Easy","Hard","Hard","Hard","Hard"])
        for design in designs {
            let frame=CGRect(x:0,y:0,width:95,height:114)
            for focused in [false,true] {
                let pack=ShelfPack(design.page,book:Scrapbook(),frame:frame,focused:focused)
                XCTAssertTrue(pack.accessibilityLabel?.contains("size \(design.sizeMark), \(design.difficulty)")==true)
            }
        }
    }

    func testShelfPlayAcceptsPullAndAccessibleFinish() throws {
        try XCTSkipIf(UIAccessibility.isReduceMotionEnabled || !UIView.areAnimationsEnabled)
        let backup=UserDefaults.standard.data(forKey:Scrapbook.key)
        let window=UIWindow(frame:UIScreen.main.bounds)
        defer {
            window.isHidden=true
            UserDefaults.standard.set(backup,forKey:Scrapbook.key)
        }
        let game=Game()
        game.isAlbum=true
        game.book=Scrapbook()
        window.rootViewController=game
        window.isHidden=false
        game.foley.quiet=true
        game.view.setNeedsLayout()
        game.view.layoutIfNeeded()
        game.presentPage(Sheet.invitations.rawValue,rewrap:true,backdrop:UIView(frame:window.bounds))
        let packet=try XCTUnwrap(game.wrapper)
        let grip=CGPoint(x:5,y:packet.bounds.height*0.135)
        XCTAssertTrue(game.view.hitTest(packet.convert(grip,to:game.view),with:nil) === packet)
        var grips=0
        packet.onGrip={grips+=1}
        packet.begin(grip)
        packet.pull(grip.offset(packet.bounds.width*0.4,0))
        XCTAssertEqual(grips,1)
        XCTAssertFalse(game.book.opened)
        UIView.setAnimationsEnabled(false)
        defer {UIView.setAnimationsEnabled(true)}
        XCTAssertTrue(packet.accessibilityActivate())
        XCTAssertTrue(game.book.opened)
        XCTAssertFalse(game.stage.isHidden)
    }

    func testIdlePlayFinishesWithoutInput() throws {
        try XCTSkipIf(UIAccessibility.isReduceMotionEnabled || !UIView.areAnimationsEnabled)
        let window=UIWindow(frame:UIScreen.main.bounds)
        let host=UIViewController()
        window.rootViewController=host
        window.isHidden=false
        defer {window.isHidden=true}
        let packet=Packet(CGRect(x:15,y:100,width:200,height:240),page:Sheet.honey.rawValue)
        host.view.addSubview(packet)
        let started=expectation(description:"First broken crimp")
        let opened=expectation(description:"Idle opening")
        let start=CACurrentMediaTime()
        packet.tearStarted={
            XCTAssertGreaterThanOrEqual(CACurrentMediaTime()-start,Tear.idleDelay)
            started.fulfill()
        }
        packet.opened={opened.fulfill()}
        packet.offerPull()
        wait(for:[started,opened],timeout:5,enforceOrder:true)
        packet.discard()
        let stars=packet.layer.sublayers?.filter {$0.animation(forKey:"unseal") != nil}
        XCTAssertEqual(stars?.count,13)
    }
}

import XCTest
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
            CGRect(x:0,y:0,width:1110,height:760)
        ].enumerated() {
            g.book.enter(i)
            g.view.frame=frame
            g.view.setNeedsLayout()
            g.view.layoutIfNeeded()
            g.rebuild()
            let rail=g.rail
            for _ in 0..<g.book.sheet.places.count {
                guard let id=g.book.waiting.first,let item=g.loose[id] else {return XCTFail("missing piece")}
                let touch=rail.convert(item.center,to:g.view)
                let rect=g.target(id)
                XCTAssertTrue(g.pageFrame.insetBy(dx:-0.01,dy:-0.01).contains(rect))
                XCTAssertEqual(Set(g.loose.keys),Set(g.book.waiting))
                g.start(id,touch)
                g.move(touch.offset(-8,-11))
                g.putBack()
                guard settle(g) else {return XCTFail("return did not finish")}
                XCTAssertFalse(item.isHidden)
                XCTAssertFalse(g.book.placed.contains(id))
                g.start(id,touch)
                let destination=CGPoint(x:rect.midX,y:rect.midY)
                g.move(destination)
                g.drop(destination)
                guard settle(g) else {return XCTFail("landing did not finish")}
                XCTAssertTrue(g.book.placed.contains(id))
                XCTAssertTrue(g.stuck[id] != nil)
                XCTAssertTrue(g.slots[id]?.isHidden==true)
                XCTAssertNil(g.grabbed)
                XCTAssertFalse(g.lock)
            }
            XCTAssertTrue(g.book.complete)
            XCTAssertEqual(g.book.placed,Scrapbook.restore().placed)
            XCTAssertTrue(g.loose.isEmpty)
        }
    }
}

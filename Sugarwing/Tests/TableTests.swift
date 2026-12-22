import XCTest
@testable import Sugarwing

@MainActor final class TableTests:XCTestCase {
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
            g.size=frame;g.area=frame
            g.rebuild()
            let rail=g.rail
            for _ in 0..<g.book.sheet.places.count {
                guard let id=g.book.waiting.first,let item=g.loose[id] else {return XCTFail("missing piece")}
                let touch=rail.convert(item.center,to:g.view)
                let rect=g.target(id)
                XCTAssertTrue(g.pageFrame.contains(rect))
                g.start(id,touch)
                g.move(touch.offset(-8,-11))
                g.putBack()
                XCTAssertFalse(item.isHidden)
                XCTAssertFalse(g.book.placed.contains(id))
                g.start(id,touch)
                let destination=CGPoint(x:rect.midX,y:rect.midY)
                g.move(destination)
                g.drop(destination)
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

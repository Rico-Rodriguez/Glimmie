import XCTest
@testable import Sugarwing

final class SugarwingTests:XCTestCase {
    func testSheetsAndAtlas(){
        let ids=Sheet.allCases.dropLast().flatMap{$0.places.map(\.id)}
        XCTAssertEqual(ids.sorted(),Array(0..<32))
        XCTAssertEqual(Art.stickers.count,32)
        XCTAssertEqual(Art.wrapper.size.width/Art.wrapper.size.height,2/3,accuracy:0.01)
        for sheet in Sheet.allCases {
            let ids=sheet.places.map(\.id)
            XCTAssertEqual(Set(ids).count,ids.count)
            for b in [CGRect(x:0,y:0,width:720,height:520),CGRect(x:0,y:0,width:335,height:500)] {
                for p in sheet.places {XCTAssertTrue(b.insetBy(dx:-1,dy:-1).contains(p.frame(in:b)),"\(p.id)")}
            }
        }
    }
    func testGame(){
        var b=Scrapbook()
        for sheet in Sheet.allCases {
            b.enter(sheet.rawValue)
            for id in b.waiting {
                let slot=CGRect(x:0,y:0,width:100,height:100)
                XCTAssertFalse(b.choose(id,center:.zero,slot:slot))
                XCTAssertTrue(b.choose(id,center:CGPoint(x:50,y:50),slot:slot))
                XCTAssertFalse(b.choose(id,center:CGPoint(x:50,y:50),slot:slot))
            }
            XCTAssertTrue(b.complete)
        }
        XCTAssertEqual(b.ribbons.count,4)
        b.replay();XCTAssertEqual(b.waiting.count,32)
        XCTAssertEqual(b.ribbons.count,4)
    }
    func testRestore(){
        let old=UserDefaults.standard.data(forKey:Scrapbook.key)
        defer {UserDefaults.standard.set(old,forKey:Scrapbook.key)}
        var b=Scrapbook();b.enter(3);b.cycle(4)
        let id=b.waiting[0]
        XCTAssertTrue(b.choose(id,center:CGPoint(x:10,y:10),slot:CGRect(x:0,y:0,width:20,height:20)))
        b.save()
        let c=Scrapbook.restore()
        XCTAssertEqual(c.waiting,b.waiting);XCTAssertEqual(c.placed,[id])
        XCTAssertEqual(c.page,3)
    }
}

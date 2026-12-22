import XCTest
@testable import Sugarwing

final class SugarwingTests:XCTestCase {
    func testReplayChangesOpeningAndRestoresIt() throws {
        var b=Scrapbook()
        for i in 0..<4 {
            b.enter(i)
            let first=Set(b.waiting)
            b.replay()
            XCTAssertNotEqual(first,Set(b.waiting))
            let restored=try JSONDecoder().decode(Scrapbook.self,from:JSONEncoder().encode(b))
            XCTAssertEqual(restored.waiting,b.waiting)
        }
    }
    func testSheetsAndAtlas(){
        let ids=Sheet.allCases.dropLast().flatMap{$0.places.map(\.id)}
        XCTAssertEqual(ids.sorted(),Array(0..<32))
        XCTAssertEqual(Art.stickers.count,32)
        for sheet in Sheet.allCases {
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
                let cuts=DieBook.shared.sheets[sheet.rawValue+(wide ? 4:0)]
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
                XCTAssertEqual(area,wide ? 976*640:640*804,accuracy:1)
            }
        }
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
        XCTAssertEqual(b.ribbons.count,4)
        b.replay();XCTAssertEqual(b.waiting.count,6)
        XCTAssertEqual(b.ribbons.count,4)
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
}

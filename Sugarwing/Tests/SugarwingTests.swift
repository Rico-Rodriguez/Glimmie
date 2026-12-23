import XCTest
@testable import Sugarwing

final class SugarwingTests:XCTestCase {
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
    func testIvoryWeldHugsInkAndLeavesDeepRecessesClear() throws {
        let format=UIGraphicsImageRendererFormat()
        format.scale=1
        let size=CGSize(width:176,height:176)
        let ink=UIGraphicsImageRenderer(size:size,format:format).image { ctx in
            UIColor.black.setFill()
            ctx.fill(CGRect(x:30,y:30,width:116,height:116))
            ctx.cgContext.clear(CGRect(x:84,y:62,width:62,height:52))
        }
        let mask=try XCTUnwrap(Relief(ink).weld.cgImage)
        let ctx=try XCTUnwrap(CGContext(data:nil,width:176,height:176,bitsPerComponent:8,
            bytesPerRow:176*4,space:CGColorSpaceCreateDeviceRGB(),
            bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue))
        ctx.draw(mask,in:CGRect(origin:.zero,size:size))
        let pixels=try XCTUnwrap(ctx.data).assumingMemoryBound(to:UInt8.self)
        func alpha(_ x:Int)->UInt8 {pixels[(88*176+x)*4+3]}
        XCTAssertGreaterThan(alpha(84),200)
        XCTAssertEqual(alpha(88),0)
        XCTAssertEqual(alpha(26),0)
    }
    func testPrintFitsEveryExistingDie() throws {
        let sheets = DieBook.shared.sheets
        XCTAssertEqual(PrintFit.sheets.count,sheets.count)
        for (index,cuts) in sheets.enumerated() {
            let wide = index >= Sheet.allCases.count
            let rect = CGRect(x:0,y:0,width:wide ? 976:640,height:wide ? 640:804)
            XCTAssertEqual(Set(PrintFit.sheets[index].keys),Set(cuts.map(\.id)))
            for cut in cuts {
                let fit = PrintFit.rect(cut,sheet:index)
                XCTAssertGreaterThan(fit.width,cut.d)
                XCTAssertEqual(fit.width,fit.height)
                XCTAssertTrue(cut.path(in:rect,wide:wide).contains(CGPoint(x:fit.midX,y:fit.midY)))
            }
        }
    }
    func testSheetsAndAtlas(){
        let ids=Sheet.allCases.filter{$0 != .party && $0 != .tour && $0 != .fair}.flatMap{$0.places.map(\.id)}
        XCTAssertEqual(ids.sorted(),Array(0..<92))
        XCTAssertEqual(Art.stickers.count,92)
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
        XCTAssertEqual(b.nextSheet(after:0),.honey)
        XCTAssertEqual(b.collection.count,12)
        b.resetCurrent()
        XCTAssertTrue(Sheet.shelf.contains(.honey))
        XCTAssertEqual(b.stars,1)
        b.ribbons=[0,3,4]
        XCTAssertEqual(b.nextSheet(after:2),.fair)
        XCTAssertEqual(b.collection.count,44)
        b.ribbons=Set(Sheet.allCases.indices)
        XCTAssertNil(b.nextSheet(after:10))
        XCTAssertEqual(b.collection.count,92)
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
        XCTAssertEqual(b.score?.total,1634)
        b.award([32,33])
        b=try JSONDecoder().decode(Scrapbook.self,from:JSONEncoder().encode(b))
        XCTAssertEqual(b.linkedThisRun?[4]?.count,2)
        XCTAssertEqual(b.score?.linkBonus,50)
        b.resetCurrent()
        XCTAssertNil(b.linkedThisRun?[4])
        XCTAssertEqual(b.bestScores?[4],1634)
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
        book.enter(Sheet.pearl.rawValue)
        book.markHint()
        book.enter(Sheet.star.rawValue)
        solve(&book)
        let first = try XCTUnwrap(book.score)
        XCTAssertEqual(first.base,1200)
        XCTAssertEqual(first.discovery,120)
        XCTAssertEqual(first.reward,264)
        XCTAssertEqual(first.unlocked,Sheet.honey.rawValue)
        XCTAssertEqual(book.albumScore,1584)
        book.lift(44);solve(&book)
        XCTAssertEqual(book.albumScore,1584)
        book.enter(Sheet.pearl.rawValue)
        book = try JSONDecoder().decode(Scrapbook.self,from:JSONEncoder().encode(book))
        XCTAssertNil(book.score)
        solve(&book)
        XCTAssertEqual(book.score?.total,1200)
        XCTAssertEqual(book.albumScore,2784)
        book.resetCurrent()
        XCTAssertNil(book.score)
        XCTAssertEqual(book.albumScore,2784)
        solve(&book)
        XCTAssertEqual(book.score?.total,1320)
        XCTAssertEqual(book.albumScore,2904)
        book.enter(Sheet.berry.rawValue)
        book.markHint();solve(&book)
        XCTAssertEqual(book.score?.unlocked,Sheet.fair.rawValue)
        XCTAssertEqual(book.score?.total,1440)
    }
}

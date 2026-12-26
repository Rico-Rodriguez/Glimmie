import UIKit

// Use the same inks and the same lead illustration on the shelf, the
// unopened foil and the header. The tear runs above the illustration.
struct PackDesign {
    let page:Int
    let ground,accent,spot:UIColor
    let art:Int
    let title:String
    // Density is a property of the die sheet. Pearl Remix shares Pearl's
    // cuts, and changing task tiers must not change the size on the foil.
    var sizeMark:String {
        switch (Sheet(rawValue:page) ?? .pearl).places.count {
        case ..<12: return "XS"
        case ..<24: return "S"
        default: return "M"
        }
    }
    var difficulty:String {Scrapbook.taskDifficulty(page)}
    private let ink=Shelf.ink
    private let cream=UIColor(hex:0xfff9e3)
    var index:Int {page == Scrapbook.shellPage ? Sheet.allCases.count:page}
    static let aspect:CGFloat=600/720
    init(_ page:Int) {
        self.page=page
        let pack=Sheet(rawValue:page) ?? .pearl
        let colors=[
            [0xc83250,0xf7ad9e,0xffd552], [0x166358,0x96dabf,0xf6bb65],
            [0x5c3892,0xe3aafa,0xffbb45], [0xce4127,0xffbd38,0x57c7b5],
            [0x087289,0x6ddccc,0xffbc59], [0x302a74,0x7e90ea,0xffcd58],
            [0xa82446,0xfc7a66,0xffd18b], [0x36316e,0x61cebc,0xffca53],
            [0xed8021,0xffc632,0xffee87], [0x942542,0xf16a41,0xffce49],
            [0x15516b,0x42b8b2,0xff9560]
        ][page == Scrapbook.shellPage ? 10:page]
        ground=UIColor(hex:colors[0]);accent=UIColor(hex:colors[1]);spot=UIColor(hex:colors[2])
        art=PrintFit.art(pack.mascot,page:page)
        switch page {
        case Scrapbook.shellPage: title="Pearl Remix"
        case Sheet.ballroom.rawValue: title="Fairy Ball"
        case Sheet.party.rawValue: title="Everyone’s Invited"
        default: title=pack.name
        }
    }

    func printPacket()->UIImage {
        if let scene=DeckScene(page:page) {
            let wrapper=scene.image("wrapper")
            // Both of these illustrations already print M / HARD.
            if scene == .tour || scene == .honey {return wrapper}
            let format=UIGraphicsImageRendererFormat()
            format.scale=wrapper.scale
            return UIGraphicsImageRenderer(size:wrapper.size,format:format).image { renderer in
                wrapper.draw(at:.zero)
                renderer.cgContext.scaleBy(x:wrapper.size.width/600,y:wrapper.size.height/720)
                printTabs()
            }
        }
        let format=UIGraphicsImageRendererFormat()
        format.scale=1;format.opaque=true
        return UIGraphicsImageRenderer(size:CGSize(width:600,height:720),format:format).image { renderer in
            let c=renderer.cgContext
            let sheet=CGRect(x:0,y:0,width:600,height:720)
            c.setFillColor(ground.cgColor);c.fill(sheet)
            c.saveGState()
            c.translateBy(x:300,y:265)
            c.setFillColor(accent.withAlphaComponent(0.48).cgColor)
            for _ in 0..<18 {
                c.move(to:.zero);c.addLine(to:CGPoint(x:-70,y:-760))
                c.addLine(to:CGPoint(x:70,y:-760));c.fillPath()
                c.rotate(by:.pi/9)
            }
            c.restoreGState()
            // Two passes of printed dots soften the edge of the spot colour.
            for row in 0..<27 {
                for col in 0..<21 {
                    let x=CGFloat(col*30+(row%2)*15),y=CGFloat(row*30+40)
                    let fade=min(1,abs(y-265)/340)
                    let r=2+fade*4
                    c.setFillColor(cream.withAlphaComponent(0.22).cgColor)
                    c.fillEllipse(in:CGRect(x:x-r,y:y-r,width:2*r,height:2*r))
                }
            }
            let sun=CGRect(x:94,y:80,width:412,height:412)
            c.setFillColor(spot.cgColor);c.fillEllipse(in:sun)
            c.setStrokeColor(cream.cgColor);c.setLineWidth(6)
            c.strokeEllipse(in:sun.insetBy(dx:-10,dy:-10))
            c.saveGState()
            c.translateBy(x:300,y:260)
            c.rotate(by:index%2==0 ? -0.09:0.08)
            c.setShadow(offset:CGSize(width:5,height:10),blur:6,color:ink.withAlphaComponent(0.56).cgColor)
            Art.stickers[art].draw(in:CGRect(x:-205,y:-205,width:410,height:410))
            c.restoreGState()

            func type(_ line:String,_ y:CGFloat,_ pointSize:CGFloat,_ color:UIColor,_ width:CGFloat) {
                let text=line as NSString
                let face=Shelf.font(pointSize)
                let descriptor=face.fontDescriptor.withDesign(.rounded) ?? face.fontDescriptor
                let measure=text.size(withAttributes:[.font:UIFont(descriptor:descriptor,size:pointSize)])
                let font=UIFont(descriptor:descriptor,size:pointSize*min(1,width/max(1,measure.width)))
                let size=text.size(withAttributes:[.font:font])
                let p=CGPoint(x:300-size.width/2,y:y-size.height/2)
                for (weight,offset,tint) in [(16,6,ink),(14,0,ink),(0,0,color)] {
                    text.draw(at:p.offset(0,CGFloat(offset)),withAttributes:[.font:font,.foregroundColor:tint,.strokeWidth:-weight])
                }
            }
            c.saveGState()
            c.translateBy(x:300,y:464)
            c.rotate(by:-0.064)
            c.translateBy(x:-300,y:-464)
            let words=title.uppercased().split(separator:" ")
            type(String(words[0]),415,101,cream,510)
            type(words.dropFirst().joined(separator:" "),506,109,spot,535)
            let swoop=UIBezierPath()
            swoop.move(to:CGPoint(x:138,y:569))
            swoop.addQuadCurve(to:CGPoint(x:553,y:579),controlPoint:CGPoint(x:310,y:536))
            swoop.addQuadCurve(to:CGPoint(x:138,y:569),controlPoint:CGPoint(x:319,y:562))
            swoop.lineWidth=9
            swoop.lineJoinStyle = .round
            ink.setStroke()
            swoop.stroke()
            accent.setFill()
            swoop.fill()
            c.restoreGState()

            for y:CGFloat in [0,691] {
                c.setFillColor(ink.withAlphaComponent(0.25).cgColor)
                c.fill(CGRect(x:0,y:y,width:600,height:29))
                for x in stride(from:0,to:600,by:8) {
                    c.setFillColor(cream.withAlphaComponent(0.5).cgColor)
                    c.fill(CGRect(x:CGFloat(x),y:y,width:3,height:29))
                }
            }
            let foil=[0.26,0.02,0.0,0.08,0.0,0.17,0.0,0.06,0.29].map{
                UIColor.white.withAlphaComponent(CGFloat($0)).cgColor
            }
            let shine=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:foil as CFArray,locations:nil)!
            c.drawLinearGradient(shine,start:.zero,end:CGPoint(x:600,y:0),options:[])
            printTabs()
        }
    }

    // The title plates extend almost to the bottom. Stack the marks over
    // the left end of the crimp, clear of the signatures and right check.
    private func printTabs() {
        func pennant(_ y:CGFloat,_ width:CGFloat,_ color:UIColor) {
            let path=UIBezierPath()
            path.move(to:CGPoint(x:0,y:y))
            path.addLine(to:CGPoint(x:width-20,y:y))
            path.addLine(to:CGPoint(x:width,y:y+28))
            path.addLine(to:CGPoint(x:width-20,y:y+56))
            path.addLine(to:CGPoint(x:0,y:y+56))
            path.close()
            color.setFill()
            path.fill()
        }
        func stamp(_ text:String,_ y:CGFloat,_ width:CGFloat,_ size:CGFloat,_ color:UIColor) {
            let string=text as NSString
            let measure=string.size(withAttributes:[.font:Shelf.font(size)])
            let font=Shelf.font(size*min(1,(width-14)/measure.width))
            let metric=string.size(withAttributes:[.font:font])
            let point=CGPoint(x:(width-metric.width)/2,y:y+(56-metric.height)/2)
            string.draw(at:point,withAttributes:[.font:font,.foregroundColor:color])
        }
        pennant(608,142,Shelf.mint)
        pennant(608,116,ink)
        stamp(sizeMark,608,100,56,.white)

        let tier=difficulty
        let width:CGFloat=tier=="Very Easy" ? 330:194
        let color=tier=="Hard" ? UIColor(hex:0xc9afff):(tier=="Easy" ? Shelf.mint:UIColor(hex:0x98ddff))
        pennant(663,width,color)
        stamp(tier.uppercased(),663,width-20,48,ink)
    }
}

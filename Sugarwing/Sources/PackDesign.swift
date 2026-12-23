import UIKit

// Use the same inks and the same lead illustration on the shelf, the
// unopened foil and the header. The tear runs above the illustration.
struct PackDesign {
    let page:Int
    let ground,accent,spot:UIColor
    let art:Int
    let title:String
    private let ink=UIColor(hex:0x281c38)
    private let cream=UIColor(hex:0xfff2ce)
    var index:Int {page == Scrapbook.shellPage ? Sheet.allCases.count:page}
    init(_ page:Int) {
        self.page=page
        let pack=Sheet(rawValue:page) ?? .pearl
        let colors=[
            [0xc83250,0xf7ad9e,0xffd552], [0x166358,0x96dabf,0xf6bb65],
            [0x5c3892,0xe3aafa,0xffbb45], [0xce4127,0xffbd38,0x57c7b5],
            [0x087289,0x6ddccc,0xffbc59], [0x302a74,0x7e90ea,0xffcd58],
            [0xa82446,0xfc7a66,0xffd18b], [0x163958,0x549290,0xf99b46],
            [0xed8021,0xffc632,0xffee87], [0x942542,0xf16a41,0xffce49],
            [0x15516b,0x42b8b2,0xff9560]
        ][page == Scrapbook.shellPage ? 10:page]
        ground=UIColor(hex:colors[0]);accent=UIColor(hex:colors[1]);spot=UIColor(hex:colors[2])
        art=PrintFit.art(pack.mascot,page:page)
        title=page == Scrapbook.shellPage ? "Pearl Remix":pack.name
    }

    func printPacket()->UIImage {
        let format=UIGraphicsImageRendererFormat()
        format.scale=1;format.opaque=true
        return UIGraphicsImageRenderer(size:CGSize(width:600,height:900),format:format).image { renderer in
            let c=renderer.cgContext
            let sheet=CGRect(x:0,y:0,width:600,height:900)
            c.setFillColor(ground.cgColor);c.fill(sheet)
            c.saveGState()
            c.translateBy(x:300,y:364)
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
                    let fade=min(1,abs(y-350)/340)
                    let r=2+fade*4
                    c.setFillColor(cream.withAlphaComponent(0.22).cgColor)
                    c.fillEllipse(in:CGRect(x:x-r,y:y-r,width:2*r,height:2*r))
                }
            }
            let sun=CGRect(x:79,y:144,width:442,height:442)
            c.setFillColor(spot.cgColor);c.fillEllipse(in:sun)
            c.setStrokeColor(cream.cgColor);c.setLineWidth(6)
            c.strokeEllipse(in:sun.insetBy(dx:-10,dy:-10))
            c.saveGState()
            c.translateBy(x:300,y:360)
            c.rotate(by:index%2==0 ? -0.09:0.08)
            c.setShadow(offset:CGSize(width:5,height:10),blur:6,color:ink.withAlphaComponent(0.56).cgColor)
            Art.stickers[art].draw(in:CGRect(x:-233,y:-233,width:466,height:466))
            c.restoreGState()

            func type(_ line:String,_ y:CGFloat,_ pointSize:CGFloat,_ color:UIColor,_ width:CGFloat) {
                let text=line as NSString
                let face=UIFont.systemFont(ofSize:pointSize,weight:.black)
                let descriptor=face.fontDescriptor.withDesign(.rounded) ?? face.fontDescriptor
                let measure=text.size(withAttributes:[.font:UIFont(descriptor:descriptor,size:pointSize)])
                let font=UIFont(descriptor:descriptor,size:pointSize*min(1,width/max(1,measure.width)))
                let size=text.size(withAttributes:[.font:font])
                let p=CGPoint(x:300-size.width/2,y:y-size.height/2)
                for (weight,offset,tint) in [(16,6,ink),(14,0,ink),(0,0,color)] {
                    text.draw(at:p.offset(0,CGFloat(offset)),withAttributes:[.font:font,.foregroundColor:tint,.strokeWidth:-weight])
                }
            }
            type("S U G A R W I N G",77,39,cream,450)
            c.saveGState()
            c.translateBy(x:300,y:702);c.rotate(by:-0.064)
            c.translateBy(x:-300,y:-702)
            let words=title.uppercased().split(separator:" ")
            type(String(words.first!),636,105,cream,527)
            type(words.dropFirst().joined(separator:" "),744,111,spot,528)
            c.restoreGState()
            for y:CGFloat in [0,856] {
                c.setFillColor(ink.withAlphaComponent(0.25).cgColor)
                c.fill(CGRect(x:0,y:y,width:600,height:44))
                for x in stride(from:0,to:600,by:8) {
                    c.setFillColor(cream.withAlphaComponent(0.47).cgColor)
                    c.fill(CGRect(x:CGFloat(x),y:y,width:3,height:44))
                }
            }
            let foil=[0.26,0.02,0.0,0.08,0.0,0.17,0.0,0.06,0.29].map{
                UIColor.white.withAlphaComponent(CGFloat($0)).cgColor
            }
            let shine=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:foil as CFArray,locations:nil)!
            c.drawLinearGradient(shine,start:.zero,end:CGPoint(x:600,y:0),options:[])
        }
    }
}

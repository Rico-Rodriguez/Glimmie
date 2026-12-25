import UIKit

// The shelf and the enlarged wrapper use the same printing and progress marks.
enum Shelf {
    static let ink=UIColor(hex:0x2b2b4f)
    static let mint=UIColor(hex:0x75edb2)
    static let paper=UIColor(hex:0xfffdf4)

    static func font(_ size:CGFloat,weight:UIFont.Weight = .black)->UIFont {
        let base=UIFont.systemFont(ofSize:size,weight:weight)
        return UIFont(descriptor:base.fontDescriptor.withDesign(.rounded) ?? base.fontDescriptor,size:size)
    }

    @MainActor @discardableResult
    static func text(_ value:String,_ size:CGFloat,in parent:UIView,_ rect:CGRect,lines:Int=1)->UILabel {
        let title=UILabel(frame:rect)
        title.text=value
        title.textColor=ink
        title.textAlignment = .center
        title.font=font(size)
        title.numberOfLines=lines
        title.adjustsFontSizeToFitWidth=true
        title.minimumScaleFactor=0.57
        parent.addSubview(title)
        return title
    }

    @MainActor static func sticker(_ button:UIButton,round:Bool=false) {
        button.backgroundColor=paper
        button.tintColor=ink
        button.layer.cornerRadius=button.bounds.width*(round ? 0.5:0.31)
        button.layer.borderColor=UIColor.white.cgColor
        button.layer.borderWidth=3
        button.shade(3,0.36)
    }

    // A clipped piece of stationery with a continuous paper grain.
    @MainActor static func slip(in parent:UIView,_ rect:CGRect,tape:Bool=false)->UIImageView {
        let strip=UIImageView(image:PaperSlip.image(rect.size, tape:tape))
        strip.frame=rect
        strip.shade(2.5,0.35)
        parent.addSubview(strip)
        return strip
    }

    @MainActor static func check(in parent:UIView,_ rect:CGRect,filled:Bool) {
        let clip=UIView(frame:rect)
        let w=rect.width
        clip.layer.cornerRadius=w*0.17
        clip.backgroundColor=filled ? mint:paper
        clip.layer.borderColor=ink.cgColor
        clip.layer.borderWidth=w*0.072
        let bar=UIView(frame:CGRect(x:w*0.27,y:-w*0.095,width:w*0.46,height:w*0.24))
        bar.backgroundColor=ink
        bar.layer.cornerRadius=w*0.09
        clip.addSubview(bar)
        let config=UIImage.SymbolConfiguration(pointSize:w*0.72,weight:.black)
        let tick=UIImageView(image:UIImage(systemName:"checkmark",withConfiguration:config))
        tick.frame=clip.bounds.insetBy(dx:w*0.1,dy:w*0.1).offsetBy(dx:0,dy:w*0.04)
        tick.contentMode = .scaleAspectFit
        tick.tintColor=filled ? ink:UIColor(hex:0x159a64)
        clip.addSubview(tick)
        clip.transform=CGAffineTransform(rotationAngle:0.1)
        parent.addSubview(clip)
    }

    @MainActor static func heading(_ book:Scrapbook,in parent:UIView,area:CGRect)->CGFloat {
        let compact=area.width>area.height
        let height=min(compact ? 90:131,max(82,area.width*0.27))
        let span=min(area.width,680)
        let block=UIView(frame:CGRect(x:area.minX,y:area.minY,width:span,height:height))
        block.isUserInteractionEnabled=false
        parent.addSubview(block)
        let brandWidth=min(156,span*0.29)
        let logo=text("Sugarwing",brandWidth*0.18,in:block,CGRect(x:3,y:0,width:brandWidth-5,height:height*0.29))
        let outline=UILabel(frame:logo.frame)
        outline.attributedText=NSAttributedString(string:"Sugarwing",attributes:[
            .strokeWidth:-16,.strokeColor:paper,.foregroundColor:paper,.font:font(brandWidth*0.18)
        ])
        outline.textAlignment = .center
        outline.adjustsFontSizeToFitWidth=true
        outline.minimumScaleFactor=logo.minimumScaleFactor
        outline.shade(2,0.45)
        block.insertSubview(outline,belowSubview:logo)
        let d=height*0.57
        let badge=UIView(frame:CGRect(x:(brandWidth-d)/2,y:height*0.265,width:d,height:d))
        badge.backgroundColor=paper
        badge.layer.cornerRadius=d/2
        badge.shade(2,0.35)
        block.addSubview(badge)
        let ring=CAShapeLayer()
        ring.path=UIBezierPath(arcCenter:CGPoint(x:d/2,y:d/2),radius:d*0.43,startAngle:-.pi/2,endAngle:1.5 * .pi,clockwise:true).cgPath
        ring.lineWidth=d*0.075
        ring.lineCap = .round
        ring.fillColor=nil
        ring.strokeColor=UIColor(hex:0xd4e5d9).cgColor
        badge.layer.addSublayer(ring)
        let progress=CAShapeLayer()
        progress.path=ring.path
        progress.lineCap = .round
        progress.lineWidth=ring.lineWidth
        progress.fillColor=nil
        progress.strokeColor=UIColor(hex:0x2bcc7b).cgColor
        progress.strokeEnd=book.rankFraction.clamped(0,1)
        badge.layer.addSublayer(progress)
        let animal=UIImageView(image:Art.stickers[68])
        animal.frame=badge.bounds.insetBy(dx:d*0.13,dy:d*0.13)
        badge.addSubview(animal)
        let rank=text(book.rankTitle,height*0.115,in:block,CGRect(x:brandWidth*0.11,y:height*0.765,width:brandWidth*0.78,height:height*0.19))
        rank.backgroundColor=paper
        rank.layer.cornerRadius=rank.bounds.height/2
        rank.clipsToBounds=true
        rank.accessibilityValue="\(Int(100*book.rankFraction)) percent"

        let left=brandWidth+6
        let width=max(48,min(span-left-55,height*3.1))
        let x=area.width>span ? max(left,area.width/2-width/2):left
        let task=slip(in:block,CGRect(x:x,y:0,width:width,height:height))
        let w=width*0.73
        check(in:task,CGRect(x:w*0.09,y:height*0.122,width:height*0.15,height:height*0.18),filled:false)
        text("Tasks",height*0.198,in:task,CGRect(x:w*0.22,y:height*0.066,width:w*0.65,height:height*0.26))
        let goal=text(book.taskTitle,height*0.127,in:task,CGRect(x:6,y:height*0.317,width:w-9,height:height*0.35),lines:2)
        goal.font=font(height*0.127,weight:.bold)
        let track=UIView(frame:CGRect(x:w*0.09,y:height*0.711,width:w*0.84,height:height*0.19))
        track.backgroundColor=UIColor(hex:0xd9e5df)
        track.layer.cornerRadius=track.bounds.height/2
        track.clipsToBounds=true
        task.addSubview(track)
        let fraction=CGFloat(book.taskProgress)/CGFloat(max(1,book.taskGoal))
        let fill=UIView(frame:CGRect(x:0,y:0,width:track.bounds.width*fraction.clamped(0,1),height:track.bounds.height))
        fill.backgroundColor=mint
        track.addSubview(fill)
        text("\(book.taskProgress)/\(book.taskGoal)",height*0.133,in:track,track.bounds)
        let rw=min(width*0.18,height*0.39)
        let mystery=text("?",rw*1.02,in:task,CGRect(x:width*0.855-rw/2,y:height*0.4-rw*0.65,width:rw,height:rw*1.3))
        mystery.backgroundColor=UIColor(hex:0x1eaa78)
        mystery.textColor=UIColor(hex:0xffef81)
        mystery.layer.cornerRadius=rw*0.14
        mystery.layer.borderWidth=2
        mystery.layer.borderColor=UIColor.white.cgColor
        mystery.clipsToBounds=true
        mystery.transform=CGAffineTransform(rotationAngle:0.12)
        text("Reward",height*0.115,in:task,CGRect(x:w,y:height*0.68,width:width-w-4,height:height*0.2))
        task.isAccessibilityElement=true
        task.accessibilityLabel="Tasks. \(book.taskTitle) \(book.taskProgress) of \(book.taskGoal). Mystery reward."
        return height
    }
}

final class ShelfPack:UIButton {
    let page:Int
    let condition:String?
    let peeks=UIView()

    init(_ id:Int,book:Scrapbook,frame:CGRect,focused:Bool=false) {
        page=id
        let locked = !book.available(id)
        let done=book.ribbons.contains(id)
        let remaining=max(1,Scrapbook.required(id)-book.stars)
        condition=locked ? "Complete \(remaining) more task\(remaining==1 ? "" : "s") to unlock!" : nil
        super.init(frame:frame)
        let w=bounds.width,h=bounds.height
        let design=PackDesign(id)
        var caption=design.title+", "+Scrapbook.taskDifficulty(id)
        if focused && !locked {
            peeks.frame=bounds
            peeks.isUserInteractionEnabled=false
            addSubview(peeks)
            let sheet=Sheet(rawValue:id) ?? .pearl
            let other=sheet.places.first(where:{$0.id != sheet.mascot})?.id ?? sheet.mascot
            for (i,art) in [design.art,PrintFit.art(other,page:id)].enumerated() {
                let d=w*(i==0 ? 0.47:0.39)
                let sticker=UIImageView(image:Art.stickers[art])
                sticker.bounds=CGRect(x:0,y:0,width:d,height:d)
                sticker.center=CGPoint(x:w*(i==0 ? 0.34:0.68),y:d*0.155)
                sticker.transform=CGAffineTransform(rotationAngle:i==0 ? -0.22:0.24)
                sticker.shade(3,0.52)
                peeks.addSubview(sticker)
            }
        }
        let art=focused && !locked && !done ? UIImageView(image:Art.packets[design.index]):StudioPrint.cover(id,saturation:locked || done ? 0:1)
        art.frame=bounds
        if focused && !locked {
            // A small break in the front crimp exposes the two printed
            // faces. Leave the back foil and both sealed corners intact.
            let recess=UIView(frame:CGRect(x:w*0.06,y:0,width:w*0.88,height:h*0.11))
            recess.backgroundColor=Shelf.ink
            insertSubview(recess,belowSubview:peeks)
            let lip=UIBezierPath()
            lip.move(to:.zero)
            lip.addLine(to:CGPoint(x:w*0.09,y:0))
            for i in 1..<68 {
                let phase=CGFloat(i)/68
                let rag=sin(CGFloat(i)*3.7)*0.008+cos(CGFloat(i)*1.3)*0.004
                lip.addLine(to:CGPoint(x:w*(0.09+phase*0.82),y:h*(0.032+0.024*sin(.pi*phase)+rag)))
            }
            lip.addLine(to:CGPoint(x:w*0.91,y:0))
            lip.addLine(to:CGPoint(x:w,y:0))
            lip.addLine(to:CGPoint(x:w,y:h))
            lip.addLine(to:CGPoint(x:0,y:h))
            lip.close()
            let mask=CAShapeLayer()
            mask.frame=bounds
            mask.path=lip.cgPath
            art.layer.mask=mask
            shade(9,0.45)
            layer.shadowPath=lip.cgPath
        } else {
            art.shade(focused ? 9:4,0.49)
            art.layer.shadowPath=UIBezierPath(rect:bounds).cgPath
        }
        addSubview(art)
        if (id == Sheet.tour.rawValue || id == Sheet.honey.rawValue) && !locked && !done {TourMotion.sheen(art,focused:focused)}
        if let condition {
            let banner=Shelf.slip(in:self,CGRect(x:-w*0.046,y:h*0.37,width:w*1.092,height:h*0.27),tape:true)
            let pad=w*0.051
            Shelf.text(condition,w*0.102,in:banner,banner.bounds.insetBy(dx:pad,dy:3),lines:2)
            banner.transform=CGAffineTransform(rotationAngle:-0.105)
            caption+=". Locked. "+condition
        } else {
            if done || book.taskIncludes(id) {
                Shelf.check(in:art,CGRect(x:w*0.80,y:h*0.785,width:w*0.15,height:w*0.18),filled:done)
            }
            let count=book.filled[id]?.count ?? 0
            if done {caption+=". Completed"}
            else if count>0 {caption+=". \(count) stickers placed"}
            else if book.unsealed?.contains(id) != true {
                caption+=". New"
                if !focused {
                    let d=w*0.34
                    let seal=Shelf.text("NEW",d*0.32,in:self,CGRect(x:w-d*0.79,y:-d*0.22,width:d,height:d))
                    seal.backgroundColor=UIColor(hex:0xeb3d56)
                    seal.textColor = .white
                    seal.layer.cornerRadius=d/2
                    seal.layer.borderColor=UIColor.white.cgColor
                    seal.layer.borderWidth=max(1.6,d*0.05)
                    seal.clipsToBounds=true
                    seal.transform=CGAffineTransform(rotationAngle:0.19)
                }
            }
        }
        accessibilityLabel=caption
        accessibilityIdentifier="shelf.pack.\(id)"
        accessibilityHint=locked ? "View unlock requirement":"View pack"
    }
    required init?(coder:NSCoder){fatalError()}
}

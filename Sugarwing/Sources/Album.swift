import UIKit

extension Game {
    func finish(_ celebrate:Bool){
        zoom.setZoomScale(1,animated:celebrate && !reduced)
        rail.subviews.forEach{$0.removeFromSuperview()}
        let span=landscape ? rail.bounds.height:rail.bounds.width
        let depth=landscape ? rail.bounds.width:rail.bounds.height
        func at(_ t:CGFloat)->CGPoint {landscape ? CGPoint(x:depth/2,y:span*t):CGPoint(x:span*t,y:depth/2)}
        let medal=UIImageView(image:UIImage(systemName:"rosette"))
        medal.frame=CGRect(x:0,y:0,width:min(depth-20,83),height:min(depth-20,83))
        medal.center=at(0.5);medal.contentMode = .scaleAspectFit
        medal.preferredSymbolConfiguration=UIImage.SymbolConfiguration(paletteColors:[ink,UIColor(hex:0xd99928)])
        medal.tintColor=ink;rail.addSubview(medal)
        let a=at(0.19),b=at(0.81)
        button(rail,"arrow.counterclockwise","Shuffle and replay",a.x,a.y,52){g in
            g.book.replay();g.book.save();g.foley.play(.turn);g.rebuild(deal:true)
        }
        let last=book.page==Sheet.allCases.count-1
        button(rail,last ? "book.fill":"arrow.right","Continue",b.x,b.y,56){g in
            if last {g.isAlbum=true}
            else {g.book.enter(g.book.page+1);g.book.save()}
            g.foley.play(.turn);g.rebuild(deal:true)
        }
        guard celebrate else{return}
        foley.play(.celebrate,weight:0.67)
        medal.bump(0.35)
        if reduced {return}
        for piece in stuck.values {
            let delay=0.65*piece.center.x/board.bounds.width
            DispatchQueue.main.asyncAfter(deadline:.now()+delay){[weak piece] in piece?.flash()}
        }
    }
    func album(){
        let y=area.minY+24
        button(view,"chevron.left","Back",area.minX+23,y){g in g.isAlbum=false;g.rebuild()}
        soundButton(area.maxX-23,y)
        let name=label("Sugarwing Tea Party",30,UIColor(hex:0xfff7d9),CGRect(x:area.minX+53,y:y-23,width:area.width-106,height:46))
        name.shade(2,0.72);view.addSubview(name)
        let content=CGRect(x:area.minX,y:area.minY+55,width:area.width,height:area.height-112)
        let cols=landscape && area.height<490 ? 4:2
        let rows=4/cols
        for sheet in Sheet.allCases {
            let i=sheet.rawValue
            let w=content.width/CGFloat(cols),h=content.height/CGFloat(rows)
            let r=CGRect(x:content.minX+w*CGFloat(i%cols),y:content.minY+h*CGFloat(i/cols),width:w,height:h).insetBy(dx:4,dy:4)
            let page=Paper(r,ink:sheet.color)
            view.addSubview(page)
            let ids=[[0,1,3],[8,6,20],[14,24,30],[5,21,2]][i]
            let d=min(r.width*0.65,(r.height-64)*0.86)
            for j in [1,2,0] {
                let v=Vinyl(ids[j],CGRect(x:0,y:0,width:d,height:d))
                v.center=CGPoint(x:r.width/2+CGFloat([0,-1,1][j])*d*0.23,y:r.height/2+CGFloat(j==0 ? 0.12:-0.07)*d)
                v.transform=CGAffineTransform(rotationAngle:[0,-0.24,0.25][j]).scaledBy(x:j==0 ? 1:0.71,y:j==0 ? 1:0.71)
                page.addSubview(v)
            }
            let caption=label(sheet.name,23,sheet.color,CGRect(x:12,y:10,width:r.width-24,height:28))
            page.addSubview(caption)
            let n=book.filled[i]?.count ?? 0
            let tally="\(n) / \(sheet.places.count)"
            let count=label((book.ribbons.contains(i) ? "★  ":"")+tally,19,sheet.color,CGRect(x:6,y:r.height-39,width:r.width-12,height:25))
            page.addSubview(count)
            let hit=UIButton(frame:page.bounds)
            hit.accessibilityLabel=sheet.name+" "+tally
            hit.addAction(UIAction{[weak self] _ in
                guard let self=self else{return}
                self.book.opened=true;self.book.enter(i);self.book.save()
                self.isAlbum=false;self.foley.play(.turn);self.rebuild(deal:true)
            },for:.touchUpInside)
            page.addSubview(hit)
        }
        let bottom=area.maxY-25
        button(view,"gift.fill","Reopen foil packet",area.midX-62,bottom){g in
            g.book.opened=false;g.book.save();g.isAlbum=false;g.rebuild()
        }
        let magnet=button(view,book.helped ? "wand.and.stars":"scope","Gentle snap assistance",area.midX,bottom){g in
            g.book.helped.toggle();g.book.save();g.foley.play(.tick);g.rebuild()
        }
        magnet.accessibilityValue=book.helped ? "On":"Off"
        button(view,book.mirror ? "hand.raised.fill":"hand.raised","Switch tray side in landscape",area.midX+62,bottom){g in
            g.book.mirror.toggle();g.book.save();g.foley.play(.tick);g.rebuild()
        }
    }
}

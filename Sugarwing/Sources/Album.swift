import UIKit

extension Game {
    func previewSticker(_ id:Int) {
        guard book.complete,let index=book.sheet.places.firstIndex(where:{$0.id==id}) else{return}
        preview?.removeFromSuperview()
        let pane=UIView(frame:view.bounds)
        pane.backgroundColor=UIColor(hex:0x291534).withAlphaComponent(0.84)
        pane.accessibilityViewIsModal=true
        view.addSubview(pane);preview=pane
        let size=min(area.width-24,area.height-98,650)
        let v=Vinyl(id,CGRect(x:0,y:0,width:size,height:size))
        v.center=CGPoint(x:area.midX,y:area.midY-8)
        v.fitEmboss(CGRect(x:0,y:0,width:1,height:1),rotation:0)
        v.shade(14,0.72)
        pane.addSubview(v)
        if let renderer=PuffCanvas(self,parent:v,held:v) {
            v.addSubview(renderer);previewSurface=renderer
            let press=TouchDepth()
            press.canvas=renderer;press.cancelsTouchesInView=false
            pane.addGestureRecognizer(press)
        }
        v.isAccessibilityElement=true;v.accessibilityLabel=Art.names[id]
        let count=book.sheet.places.count
        let cy=area.maxY-26
        let title=label(Art.names[id],21,.white,CGRect(x:area.minX+66,y:cy-21,width:area.width-132,height:42))
        pane.addSubview(title)
        button(pane,"xmark","Close",area.maxX-24,area.minY+24,48){g in g.preview?.removeFromSuperview()}
        button(pane,"chevron.left","Previous sticker",area.minX+31,cy,48){g in
            g.previewSticker(g.book.sheet.places[(index+count-1)%count].id)
        }
        button(pane,"chevron.right","Next sticker",area.maxX-31,cy,48){g in
            g.previewSticker(g.book.sheet.places[(index+1)%count].id)
        }
        for direction:UISwipeGestureRecognizer.Direction in [.left,.right] {
            let swipe=UISwipeGestureRecognizer(target:self,action:#selector(turnSticker(_:)))
            swipe.direction=direction;pane.addGestureRecognizer(swipe)
        }
        pane.tag=index
        if !reduced {v.bump(0.83)}
        foley.play(.lift,weight:0.19)
    }
    @objc func turnSticker(_ g:UISwipeGestureRecognizer) {
        guard let index=preview?.tag else{return}
        let pieces=book.sheet.places
        previewSticker(pieces[(index+pieces.count+(g.direction == .left ? 1:-1))%pieces.count].id)
    }
    func askReset(){
        let prompt=UIAlertController(title:book.sheet.name,message:"Clear all stickers from this sheet and shuffle the pieces? Your stars and other sheets stay safe.",preferredStyle:.alert)
        prompt.addAction(UIAlertAction(title:"Keep playing",style:.cancel))
        let token=epoch
        prompt.addAction(UIAlertAction(title:"Clear sheet",style:.destructive){[weak self] _ in
            guard let self=self,self.epoch==token else{return}
            self.restartSheet()
        })
        present(prompt,animated:!reduced)
    }
    func finish(_ celebrate:Bool){
        zoom.setZoomScale(1,animated:celebrate && !reduced)
        rail.subviews.forEach{$0.removeFromSuperview()}
        let span=landscape ? rail.bounds.height:rail.bounds.width
        let depth=landscape ? rail.bounds.width:rail.bounds.height
        func at(_ t:CGFloat)->CGPoint {landscape ? CGPoint(x:depth/2,y:span*t):CGPoint(x:span*t,y:depth/2)}
        let show=at(0.5)
        let medal=button(rail,"magnifyingglass","Explore finished stickers",show.x,show.y,54){g in
            if let item=g.book.sheet.places.first {g.previewSticker(item.id)}
        }
        let a=at(0.19),b=at(0.81)
        button(rail,"arrow.counterclockwise","Shuffle and replay",a.x,a.y,52){g in
            g.restartSheet()
        }
        let last=book.page==Sheet.allCases.count-1
        button(rail,last ? "book.fill":"arrow.right","Continue",b.x,b.y,56){g in
            if last {g.isAlbum=true}
            else {g.book.enter(g.book.page+1);g.book.opened=g.book.unsealed?.contains(g.book.page)==true;g.book.save()}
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
        let name=label("Sugarwing",30,UIColor(hex:0xfff7d9),CGRect(x:area.minX+53,y:y-23,width:area.width-106,height:46))
        name.shade(2,0.72);view.addSubview(name)
        let content=CGRect(x:area.minX,y:area.minY+55,width:area.width,height:area.height-112)
        let cols=landscape ? 4:2
        let rows=Sheet.allCases.count/cols
        let w=content.width/CGFloat(cols)
        let h=min(w*1.49,max(content.height/CGFloat(rows),min(content.height*0.96,w*1.26)))
        let album=UIScrollView(frame:content)
        album.contentInsetAdjustmentBehavior = .never
        album.contentSize=CGSize(width:content.width,height:CGFloat(rows)*h)
        album.alwaysBounceVertical=true
        view.addSubview(album)
        let sequence:[Sheet]=[.pearl,.star,.berry,.tour,.invitations,.treats,.ballroom,.party]
        for (pos,sheet) in sequence.enumerated() {
            let i=sheet.rawValue
            let r=CGRect(x:w*CGFloat(pos%cols),y:h*CGFloat(pos/cols),width:w,height:h).insetBy(dx:4,dy:4)
            let height=min(r.height-12,r.width*1.45)
            let width=height*2/3
            let page=UIView(frame:CGRect(x:r.midX-width/2,y:r.midY-height/2,width:width,height:height))
            let cover=UIImageView(image:Art.packets[i]);cover.frame=page.bounds
            cover.shade(4,0.65);page.addSubview(cover);album.addSubview(page)
            page.transform=CGAffineTransform(rotationAngle:[-0.04,0.045,0.026,-0.028][i%4])
            let n=book.filled[i]?.count ?? 0
            let tally="\(n) / \(sheet.places.count)"
            let status=label(book.ribbons.contains(i) ? "★  "+tally:tally,15,sheet.color,CGRect(x:width-68,y:height-28,width:69,height:24))
            status.backgroundColor=UIColor(hex:0xfff3d9)
            status.layer.cornerRadius=12;status.clipsToBounds=true
            status.layer.borderColor=UIColor(hex:0xf8c775).cgColor;status.layer.borderWidth=1.5
            page.addSubview(status)
            let hit=UIButton(frame:page.bounds)
            hit.accessibilityLabel=sheet.name+" "+tally
            hit.addAction(UIAction{[weak self] _ in
                guard let self=self else{return}
                self.book.enter(i)
                self.book.opened=self.book.unsealed?.contains(i)==true
                self.book.save()
                self.isAlbum=false;self.foley.play(.turn);self.rebuild(deal:true)
            },for:.touchUpInside)
            page.addSubview(hit)
        }
        if !reduced {album.flashScrollIndicators()}
        let bottom=area.maxY-25
        button(view,"gift.fill","Reopen foil packet",area.midX-90,bottom){g in
            g.book.opened=false;g.book.save();g.isAlbum=false;g.rebuild()
        }
        let magnet=button(view,book.helped ? "wand.and.stars":"scope","Gentle snap assistance",area.midX-30,bottom){g in
            g.book.helped.toggle();g.book.save();g.foley.play(.tick);g.rebuild()
        }
        magnet.accessibilityValue=book.helped ? "On":"Off"
        let guide=button(view,book.showOutlines == true ? "square.grid.2x2.fill":"square.dashed","Show individual piece outlines",area.midX+30,bottom){g in
            g.book.showOutlines = !(g.book.showOutlines ?? false)
            g.book.save();g.foley.play(.tick);g.rebuild()
        }
        guide.accessibilityValue=book.showOutlines == true ? "On":"Off"
        guide.tintColor=book.showOutlines == true ? ink:UIColor(hex:0x896357)
        button(view,book.mirror ? "hand.raised.fill":"hand.raised","Switch tray side in landscape",area.midX+90,bottom){g in
            g.book.mirror.toggle();g.book.save();g.foley.play(.tick);g.rebuild()
        }
    }
}

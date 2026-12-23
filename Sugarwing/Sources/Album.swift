import UIKit

extension Game {
    private var gallery:[Int] {
        if !browsingCollection {return book.sheet.places.map{book.art($0.id)}}
        let gold=book.gilded ?? []
        return book.collection.sorted{ a,b in
            if gold.contains(a) != gold.contains(b) {return gold.contains(a)}
            return a<b
        }
    }
    func previewSticker(_ id:Int) {
        guard book.complete || browsingCollection,let index=gallery.firstIndex(of:id) else{return}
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
        let count=gallery.count
        let shiny=book.gilded?.contains(id)==true
        if shiny {v.gild();v.foilSweep()}
        let tag=label((shiny ? "✦  FOIL   ·   ":"") + "\(index+1) / \(count)",16,UIColor(hex:0xffecb6),
                      CGRect(x:area.midX-95,y:area.minY+4,width:190,height:38))
        pane.addSubview(tag)
        let cy=area.maxY-26
        let title=label(Art.names[id],21,.white,CGRect(x:area.minX+66,y:cy-21,width:area.width-132,height:42))
        pane.addSubview(title)
        button(pane,"xmark","Close",area.maxX-24,area.minY+24,48){g in g.preview?.removeFromSuperview();g.browsingCollection=false}
        button(pane,"chevron.left","Previous sticker",area.minX+31,cy,48){g in
            g.previewSticker(g.gallery[(index+count-1)%count])
        }
        button(pane,"chevron.right","Next sticker",area.maxX-31,cy,48){g in
            g.previewSticker(g.gallery[(index+1)%count])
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
        let pieces=gallery
        previewSticker(pieces[(index+pieces.count+(g.direction == .left ? 1:-1))%pieces.count])
    }
    func askReset(){
        let prompt=UIAlertController(title:book.title,message:"Clear all stickers from this sheet and shuffle the pieces? Your stars and other sheets stay safe.",preferredStyle:.alert)
        prompt.addAction(UIAlertAction(title:"Keep playing",style:.cancel))
        let token=epoch
        prompt.addAction(UIAlertAction(title:"Clear sheet",style:.destructive){[weak self] _ in
            guard let self=self,self.epoch==token else{return}
            self.isAlbum=false;self.restartSheet()
        })
        present(prompt,animated:!reduced)
    }
    func album(){
        let y=area.minY+24
        let bookButton=button(view,catalogOpen ? "chevron.left":"book.fill",catalogOpen ? "Home":"All packs and stickers",area.minX+23,y){g in
            g.catalogOpen.toggle();g.transition()
        }
        bookButton.accessibilityHint=catalogOpen ? "Return to the table":"Browse all boards and your collection"
        let menu=button(view,"line.3.horizontal","Menu",area.maxX-23,y){_ in}
        menu.showsMenuAsPrimaryAction=true
        menu.menu=UIMenu(children:[
            UIAction(title:"Settings",image:UIImage(systemName:"gearshape")){[weak self] _ in
                guard let self else{return}
                let panel=PlacementSettings()
                panel.game=self
                panel.modalPresentationStyle = .pageSheet
                panel.sheetPresentationController?.detents=[.large()]
                panel.sheetPresentationController?.prefersGrabberVisible=true
                self.present(panel,animated:!self.reduced)
            },
            UIAction(title:book.quiet ? "Turn sound on":"Mute sound",
                     image:UIImage(systemName:book.quiet ? "speaker.wave.2":"speaker.slash")){[weak self] _ in
                guard let self else{return}
                self.book.quiet.toggle();self.foley.quiet=self.book.quiet;self.book.save()
                if self.book.quiet {self.foley.stop()} else {self.foley.play(.lift)}
                self.rebuild()
            },
            UIAction(title:"Reopen packet",image:UIImage(systemName:"gift")){[weak self] _ in
                guard let self else{return}
                self.presentPage(self.book.page,rewrap:true)
            },
            UIAction(title:"Restart "+book.title,image:UIImage(systemName:"arrow.counterclockwise"),
                     attributes:.destructive){[weak self] _ in self?.askReset()}
        ])
        let name=label(catalogOpen ? "My album":"Sugarwing",30,UIColor(hex:0xfff7d9),CGRect(x:area.minX+53,y:y-23,width:area.width-106,height:46))
        name.shade(2,0.72);view.addSubview(name)
        let strip=UIView(frame:CGRect(x:0,y:area.maxY-area.height*0.115,width:size.width,height:size.height-area.maxY+area.height*0.115))
        strip.backgroundColor=UIColor(hex:0x341820).withAlphaComponent(0.34)
        view.addSubview(strip)
        let sequence=catalogOpen ? book.catalog:book.homePages
        let foil=book.gilded?.count ?? 0
        let objective=book.stars==10 ? (book.collection.count==Art.names.count ? "Collect foil stickers  ·  \(foil)/\(Art.names.count)":"Complete your collection  ·  \(book.collection.count)/\(Art.names.count)") :
            "Finish a board for a star  ·  \(book.stars)/10"
        let text=catalogOpen ? "My stickers  \(book.collection.count)/\(Art.names.count)    ✦  \(foil) foil":objective
        let w=min(area.width-(landscape ? 130:30),380)
        let card=UIButton(frame:CGRect(x:area.midX-w/2,y:landscape ? area.minY+1:area.minY+57,width:w,height:46))
        card.setBackgroundImage(PaperSlip.image(card.bounds.size),for:.normal)
        card.shade(2,0.45)
        let title=label(text,16,UIColor(hex:0x41294e),card.bounds.insetBy(dx:9,dy:2))
        title.adjustsFontSizeToFitWidth=true;title.minimumScaleFactor=0.6;card.addSubview(title)
        card.accessibilityLabel=text;view.addSubview(card)
        if landscape {name.removeFromSuperview()}
        if catalogOpen {
            card.addAction(UIAction{[weak self] _ in
                guard let self else{return}
                self.browsingCollection=true
                if let first=self.gallery.first {self.previewSticker(first)}
                else {self.browsingCollection=false;self.foley.play(.tick)}
            },for:.touchUpInside)
        } else {card.isUserInteractionEnabled=false;card.accessibilityTraits = .staticText}
        let top:CGFloat=landscape ? 56:116
        let content=CGRect(x:area.minX,y:area.minY+top,width:area.width,height:area.height-top-2)
        let scroll=UIScrollView(frame:content)
        scroll.contentInsetAdjustmentBehavior = .never
        view.addSubview(scroll)
        let cols=catalogOpen ? (landscape ? 5:3) : (landscape ? 3:2)
        let rows=(sequence.count+cols-1)/cols
        let lane=content.width/CGFloat(cols)
        let step=catalogOpen ? min(290,lane*1.54):content.height/CGFloat(max(1,rows))
        scroll.contentSize=CGSize(width:content.width,height:step*CGFloat(rows))
        scroll.isScrollEnabled=catalogOpen
        for (pos,id) in sequence.enumerated() {
            let row=pos/cols,col=pos%cols
            let height=min(step-10,lane*1.40,landscape ? 255:315)
            let width=height*2/3
            let count=min(cols,sequence.count-row*cols)
            let spread=min(lane,width*1.48)
            let cx=content.width/2+(CGFloat(col)-CGFloat(count-1)/2)*spread
            let cy=step*(CGFloat(row)+0.5)
            let page=UIButton(type:.custom)
            page.bounds=CGRect(x:0,y:0,width:width,height:height)
            page.center=CGPoint(x:cx+CGFloat.random(in:-3...3),y:cy+CGFloat.random(in:-2...2))
            page.transform=CGAffineTransform(rotationAngle:CGFloat.random(in:-2...2) * .pi/180)
            scroll.addSubview(page)
            let done=book.ribbons.contains(id),locked = !book.available(id)
            let cover=StudioPrint.cover(id,saturation:locked ? 0:(done ? 0.55:1))
            cover.frame=page.bounds;cover.shade(4,0.52);page.addSubview(cover)
            let n=book.filled[id]?.count ?? 0
            let total=(Sheet(rawValue:id) ?? .pearl).places.count
            var caption=PackDesign(id).title
            let fresh = !locked && !done && book.unsealed?.contains(id) != true
            if locked || done || fresh || n>0 {
                let needs=Scrapbook.required(id)
                let stamp=locked ? "Finish \(needs) board\(needs==1 ? "":"s") to unlock":(done ? "★  Done":(fresh ? "NEW":"\(n) / \(total)"))
                let badgeWidth=locked ? width+6:min(width*0.8,72)
                let badge=label(stamp,locked ? 12:13,locked || fresh ? .white:UIColor(hex:0x533749),
                                CGRect(x:width-badgeWidth+2,y:fresh ? 5:height-28,width:badgeWidth,height:24))
                badge.backgroundColor=locked ? UIColor(hex:0x44354c):(fresh ? UIColor(hex:0xbf3854):UIColor(hex:0xffebbe))
                badge.layer.cornerRadius=10;badge.clipsToBounds=true
                badge.adjustsFontSizeToFitWidth=true;badge.minimumScaleFactor=0.42
                page.addSubview(badge);caption+=". "+stamp
            }
            page.accessibilityLabel=caption
            page.isEnabled = !locked
            page.addAction(UIAction{[weak self] _ in self?.presentPage(id)},for:.touchUpInside)
            if book.pendingPacks?.contains(id)==true && !locked {
                let token=epoch
                DispatchQueue.main.asyncAfter(deadline:.now()+0.34){[weak self,weak page] in
                    guard let self,let page,self.epoch==token,page.window != nil else{return}
                    Sparkle.scatter(on:page.layer,around:page.bounds)
                    self.foley.play(.reveal)
                    self.book.pendingPacks?.remove(id);self.book.save()
                }
            }
        }
    }
}

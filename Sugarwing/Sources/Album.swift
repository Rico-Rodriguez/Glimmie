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
    private func shelfCollection(){
        guard let first=galleryForShelf else {
            let message=UIAlertController(title:"My stickers",message:"Finish a pack to collect its stickers.",preferredStyle:.alert)
            message.addAction(UIAlertAction(title:"OK",style:.default))
            present(message,animated:!reduced)
            return
        }
        browsingCollection=true
        previewSticker(first)
    }
    private var galleryForShelf:Int? {
        book.gilded?.min() ?? book.collection.first
    }
    func album(){
        let heading=Shelf.heading(book,in:view,area:area)
        let menu=button(view,"line.3.horizontal","Menu",area.maxX-27,area.minY+25){_ in}
        Shelf.sticker(menu)
        menu.showsMenuAsPrimaryAction=true
        menu.menu=UIMenu(children:[
            UIAction(title:catalogOpen ? "Home":"All packs",image:UIImage(systemName:"book")){[weak self] _ in
                guard let self else{return}
                self.catalogOpen.toggle();self.foley.play(.turn)
                self.transition()
            },
            UIAction(title:"My stickers (\(book.collection.count)/\(Art.names.count), \(book.gilded?.count ?? 0) foil)",
                     image:UIImage(systemName:"heart")){[weak self] _ in self?.shelfCollection()},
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
        let top=area.minY+heading+4
        let bottom=area.maxY-54
        let scroll=UIScrollView(frame:CGRect(x:area.minX,y:top,width:area.width,height:max(60,bottom-top)))
        scroll.contentInsetAdjustmentBehavior = .never
        scroll.showsVerticalScrollIndicator=false
        view.addSubview(scroll)
        var pages=catalogOpen ? book.catalog:book.homePages
        // A late clear can sit beyond the six-pack home selection.
        if book.ribbons.contains(book.page),!pages.contains(book.page) {pages.append(book.page)}
        let arrival=pendingUnlock ?? Scrapbook.ladder.first{book.pendingPacks?.contains($0)==true && book.available($0)}
        pendingUnlock=nil
        if let id=arrival,book.available(id),!pages.contains(id) {pages.insert(id,at:0)}
        let rows=(pages.count+2)/3
        let lane=min(area.width*0.304,landscape ? max(104,area.height*0.38):244)
        let w=lane*0.813,h=w/PackDesign.aspect
        let step=h*1.26
        let padding=max(w*0.14,min(step*0.35,(scroll.bounds.height-CGFloat(rows)*step)*0.34))
        scroll.contentSize=CGSize(width:area.width,height:padding+CGFloat(rows)*step+6)
        for (index,id) in pages.enumerated() {
            let x=area.width/2+CGFloat(index%3-1)*lane
            let y=padding+step*(CGFloat(index/3)+0.5)
            let pack=ShelfPack(id,book:book,frame:CGRect(x:x-w/2,y:y-h/2,width:w,height:h))
            pack.addAction(UIAction{[weak self,weak pack] _ in
                guard let self,let pack else{return}
                self.focusPack(pack)
            },for:.touchUpInside)
            scroll.addSubview(pack)
            if arrival==id {
                scroll.scrollRectToVisible(pack.frame.insetBy(dx:0,dy:-8),animated:false)
                book.pendingPacks?.remove(id)
                book.save()
                welcomePack(pack)
            }
        }
        let rocket=button(view,catalogOpen ? "arrow.left":"book.fill",catalogOpen ? "Home":"All packs",area.maxX-81,area.maxY-26){g in
            g.catalogOpen.toggle();g.foley.play(.turn)
            g.transition()
        }
        if !catalogOpen {
            rocket.setImage(nil,for:.normal)
            let art=UIImageView(image:Art.stickers[184])
            art.frame=rocket.bounds.insetBy(dx:4,dy:4)
            rocket.addSubview(art)
        }
        Shelf.sticker(rocket,round:true)
        let heart=button(view,"heart.fill","My stickers",area.maxX-28,area.maxY-26){$0.shelfCollection()}
        Shelf.sticker(heart,round:true)
        heart.setImage(UIImage(systemName:"heart.fill",withConfiguration:UIImage.SymbolConfiguration(pointSize:27,weight:.black)),for:.normal)
        heart.tintColor=UIColor(hex:0xe65067)
        let smile=UIImageView(image:UIImage(systemName:"face.smiling.fill"))
        smile.frame=heart.bounds.insetBy(dx:15,dy:15)
        smile.tintColor=Shelf.paper
        heart.addSubview(smile)
    }

    private func welcomePack(_ pack:ShelfPack) {
        guard !reduced,UIView.areAnimationsEnabled else{return}
        let radius=pack.bounds.width*1.55
        let burst=UIView(frame:CGRect(x:0,y:0,width:2*radius,height:2*radius))
        burst.isUserInteractionEnabled=false
        burst.center=CGPoint(x:area.midX-area.width*0.09,y:area.midY)
        let rays=UIBezierPath()
        let origin=CGPoint(x:radius,y:radius)
        for i in 0..<20 {
            let a=CGFloat(i) * .pi/10
            rays.move(to:origin)
            rays.addLine(to:origin.offset(cos(a)*radius,sin(a)*radius))
            rays.addLine(to:origin.offset(cos(a+0.15)*radius,sin(a+0.15)*radius))
            rays.close()
        }
        let mask=CAShapeLayer()
        mask.frame=burst.bounds
        mask.path=rays.cgPath
        let glow=CAGradientLayer()
        glow.frame=burst.bounds
        glow.type = .radial
        glow.startPoint=CGPoint(x:0.5,y:0.5)
        glow.endPoint=CGPoint(x:1,y:1)
        glow.colors=[UIColor.white.cgColor,UIColor(hex:0xffdc51).cgColor,UIColor.yellow.withAlphaComponent(0).cgColor]
        glow.mask=mask
        burst.layer.addSublayer(glow)
        burst.alpha=0
        view.addSubview(burst)
        let target=pack.convert(pack.bounds,to:view)
        let gift=ShelfPack(pack.page,book:book,frame:target)
        gift.isUserInteractionEnabled=false
        view.addSubview(gift)
        pack.isHidden=true
        let scroll=pack.superview as? UIScrollView
        scroll?.isScrollEnabled=false
        gift.center=CGPoint(x:burst.center.x,y:-target.height)
        gift.transform=CGAffineTransform(rotationAngle:-0.27).scaledBy(x:1.6,y:1.6)
        lock=true
        let token=epoch
        UIView.animate(withDuration:0.41,delay:0.15,options:.curveEaseIn){
            gift.center=burst.center
            gift.transform=CGAffineTransform(rotationAngle:-0.06).scaledBy(x:1.45,y:1.45)
        } completion:{[weak self] _ in
            guard let self,self.epoch==token else{return}
            self.foley.play(.reveal)
            Sparkle.scatter(on:gift.layer,around:gift.bounds.insetBy(dx:-24,dy:-32),count:12)
            UIView.animate(withDuration:0.15){burst.alpha=1}
            UIView.animate(withDuration:0.72){burst.transform=CGAffineTransform(rotationAngle:0.56)}
            UIView.animate(withDuration:0.36,delay:0.35,options:.curveEaseInOut){
                burst.alpha=0
                gift.transform = .identity
                gift.center=CGPoint(x:target.midX,y:target.midY)
            } completion:{[weak self] _ in
                guard let self,self.epoch==token else{return}
                gift.removeFromSuperview()
                burst.removeFromSuperview()
                pack.isHidden=false
                scroll?.isScrollEnabled=true
                self.lock=false
            }
        }
    }
}

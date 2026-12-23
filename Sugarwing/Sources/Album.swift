import UIKit

extension Game {
    private var gallery:[Int] {
        if !browsingCollection {return book.sheet.places.map(\.id)}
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
            self.restartSheet()
        })
        present(prompt,animated:!reduced)
    }
    func finish(_ celebrate:Bool){
        overview(celebrate)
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
        let next=book.nextSheet(after:starsAtStart)
        let remix=celebrate && starsAtStart<2 && book.shellUnlocked
        button(rail,next==nil ? "book.fill":"arrow.right","Continue",b.x,b.y,56){g in
            if remix {g.visitRemix()}
            else if let next=next {g.visit(next)} else {g.isAlbum=true;g.foley.play(.turn);g.rebuild()}
        }
        let score = book.score ?? SheetScore(stickers:book.placed.count,usedHint:true,unlocked:nil)
        let featured = score.unlocked.flatMap { Sheet(rawValue:$0) }
            .flatMap { $0 == next ? $0:nil }
        let destination = book.sheet
        let best = book.bestScores?[book.page] ?? score.total
        let improved = score.priorBest.map { score.total > $0 } ?? false
        let record = improved ? "New best!" : "Best \(best.formatted())"
        let link = book.bestLinks?[book.page] ?? 1
        let progress = link > 1 ? "Best group ×\(link)" : "★ \(book.stars)/\(Sheet.allCases.count)"
        let summary = remix ? "Pearl Remix unlocked!" : "\(record)   ·   \(progress)"
        let width = min(430, landscape ? toolsBar.bounds.width - 114 : area.width - 18)
        let frame = landscape
            ? CGRect(x:toolsBar.frame.midX-width/2,y:toolsBar.frame.minY+1,width:width,height:46)
            : CGRect(x:area.midX-width/2,y:pageFrame.minY+3,width:width,height:74)
        let card = Tally(score:score,sheet:book.sheet,summary:summary,frame:frame)
        card.accessibilityHint = remix ? "Play Pearl Remix" : (featured.map { "Play " + $0.name } ?? "See your stickers")
        card.chime = { [weak self] in self?.foley.play(.tick,weight:0.14) }
        card.open = { [weak self] in
            guard let self else {return}
            if remix {self.visitRemix()}
            else if let reward = featured { self.visit(reward) }
            else { self.browsingCollection=true; self.previewSticker(destination.mascot) }
        }
        // The finished tray already has replay and inspection actions.
        for control in toolsBar.subviews where control is UIButton && control.center.x > 45 {
            control.isHidden = true
        }
        tally?.removeFromSuperview()
        view.addSubview(card);tally=card
        if celebrate && !reduced {
            card.transform = CGAffineTransform(translationX:0,y:-64).rotated(by:-0.04)
            card.alpha = 0
            UIView.animate(withDuration:0.48, delay:0.16, usingSpringWithDamping:0.81,
                           initialSpringVelocity:0.2, options:[.allowUserInteraction]) {
                card.transform = .identity; card.alpha = 1
            }
            card.play()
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
    func visit(_ sheet:Sheet){
        book.enter(sheet.rawValue)
        openAlbumPage()
    }
    private func visitRemix(){
        guard book.shellUnlocked else{return}
        book.enter(Scrapbook.shellPage)
        openAlbumPage()
    }
    private func openAlbumPage(){
        book.opened=book.unsealed?.contains(book.page)==true
        book.save();isAlbum=false;foley.play(.turn);rebuild(deal:true)
    }
    @discardableResult private func paperCard(_ title:String,_ detail:String,_ face:Sheet,at y:CGFloat)->UIButton {
        let width=min(area.width-18,420)
        let box=UIButton(type:.custom)
        box.frame=CGRect(x:area.midX-width/2,y:y,width:width,height:72)
        box.accessibilityLabel=title+", "+detail
        box.backgroundColor=UIColor(hex:0xfff6e0)
        box.layer.cornerRadius=16;box.layer.cornerCurve = .continuous
        box.layer.borderWidth=2;box.layer.borderColor=UIColor(hex:0xffdfa4).cgColor
        box.shade(3.2,0.42)
        let mascot=UIImageView(image:Art.stickers[face.mascot])
        mascot.frame=CGRect(x:6,y:3,width:66,height:66)
        mascot.transform=CGAffineTransform(rotationAngle:-0.12)
        mascot.shade(1.7,0.49);box.addSubview(mascot)
        let headline=label(title,18,UIColor(hex:0x44284d),CGRect(x:70,y:10,width:width-88,height:25))
        let subtitle=label(detail,13,face.color,CGRect(x:70,y:36,width:width-88,height:24))
        for l in [headline,subtitle] {
            l.adjustsFontSizeToFitWidth=true;l.minimumScaleFactor=0.55
            box.addSubview(l)
        }
        view.addSubview(box)
        return box
    }
    func album(){
        let y=area.minY+24
        button(view,"chevron.left","Back",area.minX+23,y){g in g.isAlbum=false;g.rebuild()}
        soundButton(area.maxX-23,y)
        let name=label("Sugarwing",30,UIColor(hex:0xfff7d9),CGRect(x:area.minX+53,y:y-23,width:area.width-106,height:46))
        name.shade(2,0.72);view.addSubview(name)
        let owned=book.collection.count
        let link=book.bestLinks?.values.max() ?? 1
        let challenge=link>1 ? "Best group ×\(link)" : "Join two stickers for foil"
        let task="★  \(book.stars) / \(Sheet.allCases.count)   ·   \(challenge)"
        let score = book.albumScore > 0 ? "   ·   \(book.albumScore.formatted()) pts" : ""
        let detail=owned>0 ? "My stickers  \(owned) / \(Art.names.count)    ✦  \(book.gilded?.count ?? 0) foil"+score : "Choose any pack to start your collection"
        let top:CGFloat=landscape ? 54:138
        let content=CGRect(x:area.minX,y:area.minY+top,width:area.width,height:area.height-top-57)
        let cols=landscape ? 5:3
        var sequence=Sheet.shelf.map(\.rawValue)
        if book.shellUnlocked {sequence.insert(Scrapbook.shellPage,at:1)}
        let rows=(sequence.count+cols-1)/cols
        let card=paperCard(task,detail,book.sheet,at:area.minY+(landscape ? 0:54))
        if landscape {
            name.removeFromSuperview()
            card.transform=CGAffineTransform(scaleX:0.69,y:0.69)
            card.center=CGPoint(x:area.midX,y:y)
        }
        card.addAction(UIAction{[weak self,weak card] _ in
            guard let self=self else{return}
            self.browsingCollection=true
            if let id=self.gallery.first {self.previewSticker(id)}
            else {self.browsingCollection=false;card?.bump();self.foley.play(.tick)}
        },for:.touchUpInside)
        let w=content.width/CGFloat(cols)
        let h=min(w*1.53,max(content.height/CGFloat(rows),w*1.31))
        let album=UIScrollView(frame:content)
        album.contentInsetAdjustmentBehavior = .never
        album.contentSize=CGSize(width:content.width,height:CGFloat(rows)*h)
        album.alwaysBounceVertical=true
        view.addSubview(album)
        for (pos,i) in sequence.enumerated() {
            let r=CGRect(x:w*CGFloat(pos%cols),y:h*CGFloat(pos/cols),width:w,height:h).insetBy(dx:4,dy:4)
            let height=min(r.height-12,r.width*1.45)
            let width=height*2/3
            let page=UIView(frame:CGRect(x:r.midX-width/2,y:r.midY-height/2,width:width,height:height))
            if i==Scrapbook.shellPage {
                let shell=UIButton(type:.custom)
                shell.frame=page.bounds
                shell.backgroundColor=UIColor(hex:0x165465)
                shell.layer.cornerRadius=width*0.13
                shell.layer.borderWidth=3
                shell.layer.borderColor=UIColor(hex:0xffd987).cgColor
                shell.shade(4,0.55)
                let pearl=UIImageView(image:Art.stickers[35])
                pearl.frame=CGRect(x:width*0.04,y:height*0.17,width:width*0.92,height:width*0.92)
                pearl.transform=CGAffineTransform(rotationAngle:-0.16)
                pearl.shade(3);shell.addSubview(pearl)
                let count=book.filled[i]?.count ?? 0
                let action=count==0 ? "▶" : "\(count) / 12"
                shell.addSubview(label("Pearl Remix",width*0.14,UIColor(hex:0xffefbf),
                                       CGRect(x:4,y:height*0.04,width:width-8,height:height*0.16)))
                shell.addSubview(label(action,width*0.15,.white,
                                       CGRect(x:4,y:height*0.81,width:width-8,height:height*0.15)))
                shell.accessibilityLabel="Pearl Remix, bonus puzzle, \(count) of 12"
                shell.addAction(UIAction{[weak self] _ in
                    guard let self,!self.lock else{return}
                    self.visitRemix()
                },for:.touchUpInside)
                page.addSubview(shell);album.addSubview(page)
                continue
            }
            guard let sheet=Sheet(rawValue:i) else{continue}
            let cover=UIImageView(image:Art.packets[i]);cover.frame=page.bounds
            cover.shade(4,0.65);page.addSubview(cover);album.addSubview(page)
            page.transform=CGAffineTransform(rotationAngle:[-0.04,0.045,0.026,-0.028][i%4])
            let n=book.filled[i]?.count ?? 0
            let tally="\(n) / \(sheet.places.count)"
            let stamp=book.ribbons.contains(i) ? "★ "+tally:tally
            let status=label(stamp,12,sheet.color,CGRect(x:width-59,y:height-24,width:60,height:22))
            status.backgroundColor=UIColor(hex:0xfff3d9)
            status.layer.cornerRadius=10;status.clipsToBounds=true
            status.layer.borderColor=UIColor(hex:0xf8c775).cgColor;status.layer.borderWidth=1.5
            page.addSubview(status)
            if book.ribbons.contains(i) {
                let seal=UIImageView(image:Art.stickers[35])
                let d=min(width*0.39,46)
                seal.frame=CGRect(x:-1,y:0,width:d,height:d)
                seal.backgroundColor=UIColor(hex:0xffe29a)
                seal.layer.cornerRadius=d/2
                seal.layer.borderColor=UIColor(hex:0xfff3da).cgColor
                seal.layer.borderWidth=1.5
                seal.transform=CGAffineTransform(rotationAngle:-0.22)
                seal.shade(1.5);page.addSubview(seal)
            }
            if sheet.spotlightStar>0 && book.unsealed?.contains(i) != true && !book.ribbons.contains(i) {
                let fresh=label("NEW",12,.white,CGRect(x:width-45,y:5,width:48,height:23))
                fresh.backgroundColor=UIColor(hex:0xda2854);fresh.layer.cornerRadius=10;fresh.clipsToBounds=true
                fresh.transform=CGAffineTransform(rotationAngle:0.13)
                page.addSubview(fresh)
            }
            let hit=UIButton(frame:page.bounds)
            hit.accessibilityLabel=sheet.name+" "+tally
            hit.addAction(UIAction{[weak self,weak page] _ in
                guard let self=self,!self.lock else{return}
                if self.reduced || !UIView.areAnimationsEnabled {self.visit(sheet);return}
                let token=self.epoch
                self.lock=true
                self.foley.play(.lift,weight:0.17)
                let cover=UIImageView(image:Art.packets[i])
                cover.frame=(page?.convert(page?.bounds ?? .zero,to:self.view)) ?? .zero
                cover.shade(8,0.58);self.view.addSubview(cover);page?.alpha=0
                let high=min(self.area.height*0.86,self.area.width*1.32)
                UIView.animate(withDuration:0.32,delay:0,options:[.curveEaseInOut]){
                    cover.center=CGPoint(x:self.area.midX,y:self.area.midY)
                    cover.bounds.size=CGSize(width:high*2/3,height:high)
                }completion:{_ in
                    guard self.epoch==token else{return}
                    self.lock=false;self.visit(sheet)
                }
            },for:.touchUpInside)
            page.addSubview(hit)
        }
        if !reduced {album.flashScrollIndicators()}
        let bottom=area.maxY-25
        let step=min(60,area.width/5)
        button(view,"gift.fill","Reopen foil packet",area.midX-2*step,bottom){g in
            g.book.opened=false;g.book.save();g.isAlbum=false;g.rebuild()
        }
        let tapHints=button(view,book.helped ? "wand.and.stars":"scope","Highlight matching tray sticker when tapping the sheet",area.midX-step,bottom){g in
            g.book.helped.toggle();g.book.save();g.foley.play(.tick);g.rebuild()
        }
        tapHints.accessibilityValue=book.helped ? "On":"Off"
        let guide=button(view,book.showOutlines == true ? "square.grid.2x2.fill":"square.dashed","Show individual piece outlines",area.midX,bottom){g in
            g.book.showOutlines = !(g.book.showOutlines ?? false)
            g.book.save();g.foley.play(.tick);g.rebuild()
        }
        guide.accessibilityValue=book.showOutlines == true ? "On":"Off"
        guide.tintColor=book.showOutlines == true ? ink:UIColor(hex:0x896357)
        button(view,book.mirror ? "hand.raised.fill":"hand.raised","Switch tray side in landscape",area.midX+step,bottom){g in
            g.book.mirror.toggle();g.book.save();g.foley.play(.tick);g.rebuild()
        }
        button(view,"slider.horizontal.3","Sticker placement settings",area.midX+2*step,bottom){g in
            let panel=PlacementSettings()
            panel.game=g
            panel.modalPresentationStyle = .pageSheet
            panel.sheetPresentationController?.detents=[.medium(),.large()]
            panel.sheetPresentationController?.prefersGrabberVisible=true
            g.present(panel,animated:!g.reduced)
        }
    }
}

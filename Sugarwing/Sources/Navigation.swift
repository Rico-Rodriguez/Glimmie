import UIKit

enum PaperSlip {
    static func image(_ size:CGSize,tape:Bool=false)->UIImage {
        UIGraphicsImageRenderer(size:size).image { output in
            let c=output.cgContext
            let rect=CGRect(origin:.zero,size:size)
            let edge=UIBezierPath()
            for side in 0...1 {
                let n=max(1,Int(size.width/4))
                for i in 0...n {
                    let x=CGFloat(side==0 ? i:n-i)*size.width/CGFloat(n)
                    let rag=2+sin(x*0.19+CGFloat(side))+cos(x*0.69)
                    let point=CGPoint(x:x,y:side==0 ? rag:size.height-rag)
                    if side==0 && i==0 {edge.move(to:point)} else {edge.addLine(to:point)}
                }
            }
            edge.close();edge.addClip()
            (tape ? UIColor(hex:0x99ea77):Shelf.paper).setFill();c.fill(rect)
            UIColor(patternImage:Pulp.fibres).setFill();c.fill(rect)
        }
    }
}

extension Game {
    func transition(deal:Bool=false){
        guard !reduced,view.window != nil,UIView.areAnimationsEnabled else {rebuild(deal:deal);return}
        UIView.transition(with:view,duration:0.25,options:[.transitionCrossDissolve,.allowAnimatedContent]){
            self.rebuild(deal:deal)
        }
    }
    func goHome(){
        guard !lock else{return}
        func arrive(){
            self.catalogOpen=false
            self.isAlbum=true
            self.foley.play(.turn)
            if self.pendingUnlock != nil {self.rebuild()} else {self.transition()}
        }
        guard book.opened,!book.complete,!reduced,view.window != nil else{arrive();return}
        lock=true
        let token=epoch
        overview(true)
        DispatchQueue.main.asyncAfter(deadline:.now()+0.60){[weak self] in
            guard let self,self.epoch==token else{return}
            arrive()
        }
    }

    var shelfFocusFrame:CGRect {
        let heightLimit=min(area.height*0.61,max(106,area.height-135))
        let width=min(area.width*0.55,heightLimit*PackDesign.aspect,475)
        let height=width/PackDesign.aspect
        return CGRect(x:area.midX-width/2,y:area.midY-height/2,width:width,height:height)
    }

    private func shelfBack(in parent:UIView,action:@escaping (Game)->Void) {
        let back=button(parent,"arrow.left","Back to packs",area.minX+37,area.maxY-33,50,action)
        back.backgroundColor = .clear
        back.layer.borderWidth=0
        back.setBackgroundImage(PaperSlip.image(back.bounds.size),for:.normal)
        back.transform=CGAffineTransform(rotationAngle:-0.065)
    }

    private func shelfPlay(in parent:UIView,action:@escaping (Game)->Void) {
        let w=min(162,max(98,area.width*0.31))
        let button=UIButton(type:.custom)
        button.frame=CGRect(x:area.midX-w/2,y:area.maxY-59,width:w,height:52)
        button.setTitle("PLAY",for:.normal)
        button.setTitleColor(Shelf.ink,for:.normal)
        button.titleLabel?.font=Shelf.font(28)
        button.backgroundColor=Shelf.mint
        button.layer.cornerRadius=24
        button.layer.borderColor=UIColor.white.cgColor
        button.layer.borderWidth=3
        button.shade(3,0.4)
        button.accessibilityIdentifier="shelf.play"
        button.addAction(UIAction{[weak self] _ in
            guard let self,!self.lock else{return}
            action(self)
        },for:.touchUpInside)
        parent.addSubview(button)
    }

    func focusPack(_ source:ShelfPack) {
        guard !lock,isAlbum else{return}
        let overlay=UIView(frame:view.bounds)
        overlay.accessibilityViewIsModal=true
        overlay.accessibilityIdentifier="shelf.focus"
        view.addSubview(overlay)
        let blur=UIVisualEffectView(effect:nil)
        blur.frame=overlay.bounds
        overlay.addSubview(blur)
        let id=source.page
        let focus=ShelfPack(id,book:book,frame:shelfFocusFrame,focused:true)
        focus.isUserInteractionEnabled=false
        focus.accessibilityTraits = .staticText
        overlay.addSubview(focus)
        let controls=UIView(frame:overlay.bounds)
        overlay.addSubview(controls)
        let motion = !reduced && UIView.areAnimationsEnabled
        let home=source.convert(source.bounds,to:view)
        let center=focus.center
        let scale=home.width/focus.bounds.width
        let origin=CGPoint(x:home.midX,y:home.midY)
        let small=CGAffineTransform(scaleX:scale,y:scale)
        let tuck=CGAffineTransform(translationX:0,y:focus.bounds.width*0.33)
        source.isHidden=true
        controls.alpha=0
        focus.peeks.transform=tuck
        if motion {
            focus.center=origin
            focus.transform=small
        }
        foley.play(.bloom)
        UIView.animate(withDuration:motion ? 0.34:0,delay:0,options:.curveEaseInOut) {
            blur.effect=UIBlurEffect(style:.systemUltraThinMaterialLight)
            focus.center=center
            focus.transform = .identity
        }
        UIView.animate(withDuration:motion ? 0.24:0,delay:motion ? 0.21:0,options:.curveEaseOut) {
            controls.alpha=1
            focus.peeks.transform = .identity
        }
        shelfBack(in:controls){[weak overlay,weak source,weak focus,weak controls,weak blur] _ in
            guard let overlay,let focus else{return}
            overlay.isUserInteractionEnabled=false
            UIView.animate(withDuration:motion ? 0.27:0,animations:{
                controls?.alpha=0
                blur?.effect=nil
                focus.peeks.transform=tuck
                focus.transform=small
                focus.center=origin
            }){_ in
                overlay.removeFromSuperview()
                source?.isHidden=false
                UIAccessibility.post(notification:.screenChanged,argument:source)
            }
        }
        if let condition=focus.condition {
            let h=min(50,max(32,area.height*0.075))
            let y=min(area.maxY-33-h/2,shelfFocusFrame.maxY+16)
            let w=min(max(164,area.width*0.58),353)
            let note=Shelf.slip(in:controls,CGRect(x:area.midX-w/2,y:y,width:w,height:h))
            Shelf.text(condition,17,in:note,note.bounds.insetBy(dx:9,dy:4),lines:2)
            note.transform=CGAffineTransform(rotationAngle:0.035)
        } else {
            shelfPlay(in:controls){[weak overlay,weak focus,weak controls,weak blur] game in
                guard let overlay,let focus,let blur else{return}
                game.lock=true
                let token=game.epoch
                UIView.animate(withDuration:motion ? 0.14:0,animations:{
                    controls?.alpha=0
                    focus.peeks.transform=tuck
                }){[weak game] _ in
                    guard let game,game.epoch==token else{return}
                    // Keep the real, scrolled shelf behind the tear. Only
                    // PLAY changes the current page or prepares a deal.
                    let previous=UIView(frame:game.view.bounds)
                    for item in game.view.subviews where item !== overlay {previous.addSubview(item)}
                    previous.addSubview(blur)
                    previous.isUserInteractionEnabled=false
                    previous.accessibilityElementsHidden=true
                    game.lock=false
                    game.presentPage(id,rewrap:true,backdrop:previous)
                }
            }
        }
        UIAccessibility.post(notification:.screenChanged,argument:focus)
    }

    // Also reachable from the menu and after a size change mid-tear.
    func packetControls(_ packet:Packet) {
        shelfBack(in:view){$0.goHome()}
        shelfPlay(in:view){[weak packet] game in
            game.lock=true
            packet?.autoTear()
        }
    }

    func presentPage(_ id:Int,rewrap:Bool=false,backdrop:UIView?=nil){
        guard !lock,book.openPage(id) else{return}
        if rewrap {book.opened=false}
        book.save()
        catalogOpen=false
        isAlbum=false
        foley.play(.tick,weight:0.17)
        if let backdrop {
            menuBackdrop=backdrop
            rebuild()
            guard let packet=wrapper else{return}
            view.insertSubview(backdrop,belowSubview:packet)
            lock=true
            packet.isUserInteractionEnabled=false
            packet.autoTear()
        } else {
            transition(deal:true)
        }
    }
}

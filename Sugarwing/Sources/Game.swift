import UIKit
import CoreMotion

@main final class AppDelegate:UIResponder,UIApplicationDelegate {
    var window:UIWindow?
    func application(_ application:UIApplication,didFinishLaunchingWithOptions options:[UIApplication.LaunchOptionsKey:Any]?=nil)->Bool {
        DispatchQueue.global(qos:.userInitiated).async { _ = PuffEngine.shared }
        let w=UIWindow(frame:UIScreen.main.bounds)
        w.rootViewController=Game()
        w.makeKeyAndVisible();window=w
        return true
    }
}

final class Game:UIViewController,UIScrollViewDelegate {
    var book=Scrapbook.restore()
    let foley=Foley()
    let motion=CMMotionManager()
    var size:CGRect = .zero
    var area:CGRect = .zero
    var landscape:Bool {area.width>area.height}
    weak var surface:PuffCanvas?
    weak var traySurface:PuffCanvas?
    weak var carried:PuffCanvas?
    weak var preview: UIView?
    weak var previewSurface: PuffCanvas?
    weak var wrapper:Packet?
    var stage=UIView()
    var board=UIView()
    var zoom=UIScrollView()
    var rail=UIView()
    var slots=[Int:Well]()
    var stuck=[Int:Vinyl]()
    var loose=[Int:Vinyl]()
    var choice:Int?
    var selected:Vinyl? {choice.flatMap{loose[$0]}}
    var grabbed:Vinyl?
    var origin:CGPoint = .zero
    var pressPoint:CGPoint = .zero
    var leaning:CGFloat=0
    var near=false
    var dragStarted=false
    var peelStep=0
    var lastRelease:CFTimeInterval=0
    var lock=false
    var lastHint:Int?
    var countLabel=UILabel()
    var isAlbum=false
    var pageFrame:CGRect = .zero
    var epoch=0
    var ink:UIColor {book.sheet.color}
    var reduced:Bool {UIAccessibility.isReduceMotionEnabled}
    override var prefersStatusBarHidden:Bool {true}
    override var prefersHomeIndicatorAutoHidden:Bool {true}
    #if DEBUG
    override func viewDidAppear(_ animated:Bool) {
        super.viewDidAppear(animated)
        guard let inspect=UserDefaults.standard.string(forKey:"inspect") else{return}
        DispatchQueue.main.asyncAfter(deadline:.now()+0.4) {
            let path=URL(fileURLWithPath:NSHomeDirectory()).appendingPathComponent("Documents/ready.txt")
            try? inspect.write(to:path,atomically:true,encoding:.utf8)
        }
    }
    #endif
    override func viewDidLoad(){
        super.viewDidLoad()
        view.backgroundColor=UIColor(hex:0xeeae78)
        #if DEBUG
        if let inspect=UserDefaults.standard.string(forKey:"inspect"){
            book=Scrapbook();book.opened = !["cover","tear","demo"].contains(inspect)
            let pages=["playing":1,"tear":6,"master":3,"detail":3,"eleven":3,"lifting":3,"cover":3,"six":3,"reset":3,"guided":4,"demo":4,"pearl":4,"star":5,"berry":6,"tour":7]
            book.enter(pages[inspect] ?? 0)
            isAlbum=inspect=="album"
            let n=inspect=="completed" ? 8:inspect=="playing" ? 5:0
            book.filled[book.page]=Set(book.sheet.places.prefix(n).map(\.id))
            if inspect=="six" || inspect=="reset" {
                book.filled[3]=Set(book.waiting)
                if inspect=="reset" {book.resetCurrent()}
            }
            if inspect=="guided" {book.showOutlines=true}
            if ["eleven","lifting"].contains(inspect){
                // Reproduce a late two-piece opening, without touching the real save.
                book.filled[3]=[0,5,6,14,21,25,19,20,31,7,15]
                let rest=book.sheet.places.map(\.id).filter{!book.placed.contains($0)}
                book.order[3]=[12,13]+rest.filter{$0 != 12 && $0 != 13}+Array(book.placed)
            }
            if book.complete {let current=book.page;book.ribbons.insert(current)}
        }
        #endif
        foley.quiet=book.quiet
        NotificationCenter.default.addObserver(self,selector:#selector(suspend),name:UIApplication.willResignActiveNotification,object:nil)
        NotificationCenter.default.addObserver(self,selector:#selector(tilt),name:UIApplication.didBecomeActiveNotification,object:nil)
        NotificationCenter.default.addObserver(self,selector:#selector(tilt),name:UIAccessibility.reduceMotionStatusDidChangeNotification,object:nil)
    }
    @objc func suspend(){
        motion.stopAccelerometerUpdates();foley.stop()
        if grabbed != nil {rebuild()}
    }
    @objc func tilt(){
        motion.stopAccelerometerUpdates()
        guard motion.isAccelerometerAvailable,!reduced else{return}
        motion.accelerometerUpdateInterval=1/20
        var dx:CGFloat=0
        motion.startAccelerometerUpdates(to:.main){[weak self] reading,_ in
            guard let self=self,let a=reading?.acceleration else{return}
            let o=self.view.window?.windowScene?.interfaceOrientation
            let x=o == .landscapeLeft ? a.y:(o == .landscapeRight ? -a.y:a.x)
            dx=0.8*dx+0.2*CGFloat(x)
            self.leaning=dx
            if let focus=self.previewSurface {focus.updateLighting(dx,1);return}
            self.wrapper?.shine(dx)
            self.surface?.updateLighting(dx,self.zoom.zoomScale)
            self.traySurface?.updateLighting(dx,1)
            self.carried?.updateLighting(dx,1)
            if self.zoom.zoomScale>1.01 && self.grabbed==nil && !self.lock {self.projectSheet();self.scrollViewDidScroll(self.zoom)}
            let flat:[Vinyl]=self.zoom.zoomScale>1.01 ? []:Array(self.stuck.values)
            for piece in flat+Array(self.loose.values) {
                let xy=piece.center.offset(-self.zoom.contentOffset.x/self.zoom.zoomScale,-self.zoom.contentOffset.y/self.zoom.zoomScale)
                let phase=(xy.x+xy.y*0.32)/max(1,self.board.bounds.width)
                piece.glint(dx*0.96+(0.60-phase)*0.84)
            }
        }
    }
    override func viewDidLayoutSubviews(){
        super.viewDidLayoutSubviews()
        let rect=view.safeAreaLayoutGuide.layoutFrame.insetBy(dx:6,dy:5)
        if size != view.bounds || area != rect {
            area=rect;size=view.bounds
            rebuild()
        }
    }
    func rebuild(deal:Bool=false){
        guard area.width>150,area.height>150 else{return}
        epoch+=1
        zoom.delegate=nil
        surface=nil;carried=nil;traySurface=nil
        view.subviews.forEach{$0.removeFromSuperview()}
        choice=nil;lastHint=nil;grabbed=nil;near=false;dragStarted=false;lock=false
        slots=[:];stuck=[:];loose=[:]
        let wood=UIImageView(image:Art.desk)
        wood.contentMode = .scaleAspectFill;wood.frame=view.bounds
        view.addSubview(wood)
        let stain=CAGradientLayer()
        stain.frame=wood.bounds
        stain.colors=[0x873f24,0x67260f,0x371314].map{UIColor(hex:$0).withAlphaComponent(0.31).cgColor}
        wood.layer.addSublayer(stain)
        if isAlbum {album();return}
        if !book.opened {
            table(false)
            stage.isHidden=true;rail.isHidden=true
            cover();return
        }
        table(deal)
    }
    @discardableResult func button(_ parent:UIView,_ symbol:String,_ name:String,_ x:CGFloat,_ y:CGFloat,_ d:CGFloat=44,_ action:@escaping (Game)->Void)->UIButton {
        let b=UIButton(type:.custom)
        b.frame=CGRect(x:x-d/2,y:y-d/2,width:d,height:d)
        b.setImage(UIImage(systemName:symbol,withConfiguration:UIImage.SymbolConfiguration(pointSize:d*0.45,weight:.bold)),for:.normal)
        b.backgroundColor=UIColor(hex:0xfffae9);b.tintColor=ink
        b.layer.cornerRadius=d/2;b.layer.borderWidth=1.5;b.layer.borderColor=UIColor(hex:0xe6bb80).cgColor
        b.shade(2.7);b.accessibilityLabel=name
        b.addAction(UIAction{[weak self] _ in
            guard let self=self,self.grabbed==nil,!self.lock else{return}
            action(self)
        },for:.touchUpInside)
        parent.addSubview(b)
        return b
    }
    func soundButton(_ x:CGFloat,_ y:CGFloat){
        button(view,book.quiet ? "speaker.slash.fill":"speaker.wave.2.fill","Sound",x,y){g in
            g.book.quiet.toggle();g.foley.quiet=g.book.quiet;g.book.save()
            if g.book.quiet {g.foley.stop()} else {g.foley.play(.lift)}
            g.rebuild()
        }
    }
    func cover(){
        let h=min(area.height*0.86,area.width*1.32)
        let w=h*2/3
        let packet=Packet(CGRect(x:area.midX-w/2,y:area.midY-h/2,width:w,height:h),sheet:book.sheet)
        wrapper=packet
        packet.ripped={[weak self] force in self?.foley.play(.foil,weight:0.14+0.37*force)}
        packet.opened={[weak self,weak packet] in
            guard let self=self,let packet=packet,packet.superview != nil else{return}
            self.openPack(packet)
        }
        view.addSubview(packet)
        #if DEBUG
        if UserDefaults.standard.string(forKey:"inspect")=="tear" {
            packet.begin(CGPoint(x:10,y:0.135*h));packet.pull(CGPoint(x:0.57*w,y:0.02*h))
        }
        if UserDefaults.standard.string(forKey:"inspect")=="demo" {
            DispatchQueue.main.asyncAfter(deadline:.now()+1.2){[weak packet] in packet?.autoTear()}
        }
        #endif
        soundButton(area.maxX-23,area.minY+24)
        button(view,"book.fill","Album",area.minX+23,area.minY+24){g in g.isAlbum=true;g.rebuild()}
    }
    func openPack(_ packet:Packet){
        book.opened=true
        if book.unsealed==nil {book.unsealed=[]}
        let openedPage=book.page
        book.unsealed?.insert(openedPage)
        book.save();foley.play(.release,weight:0.7)
        // The sheet was laid out while the pouch was sealed. Avoid
        // decoding or painting puzzle pieces on the last frame of a rip.
        for child in view.subviews where child is UIButton {child.removeFromSuperview()}
        stage.isHidden=false;rail.isHidden=false
        let token=epoch
        guard !reduced,UIView.areAnimationsEnabled else{packet.removeFromSuperview();return}
        // The playable sheet is behind the foil. It comes up through the
        // mouth while the empty sleeve and torn ribbon go their own ways.
        lock=true
        packet.isUserInteractionEnabled=false
        let end=stage.center
        let fit=min(packet.bounds.width*0.87/stage.bounds.width,packet.bounds.height*0.73/stage.bounds.height)
        stage.transform=CGAffineTransform(scaleX:fit,y:fit)
        stage.center=packet.center.offset(0,packet.bounds.height*0.04)
        rail.alpha=0;stage.isUserInteractionEnabled=false
        packet.discard()
        UIView.animateKeyframes(withDuration:0.83,delay:0,options:[.calculationModeCubic],animations:{
            UIView.addKeyframe(withRelativeStartTime:0,relativeDuration:0.37){
                self.stage.center=packet.center.offset(0,-packet.bounds.height*0.11)
            }
            UIView.addKeyframe(withRelativeStartTime:0.29,relativeDuration:0.71){
                self.stage.center=end;self.stage.transform = .identity
            }
        }){_ in
            guard self.epoch==token else{return}
            self.foley.play(.turn)
            self.lock=false;self.stage.isUserInteractionEnabled=true;self.rail.alpha=1
            if !self.book.complete {self.refill(true);self.scheduleFocus()}
            #if DEBUG
            if UserDefaults.standard.string(forKey:"inspect")=="demo" {self.demo()}
            #endif
        }
    }
    func restartSheet(){
        book.resetCurrent()
        book.save()
        foley.play(.turn)
        rebuild(deal:true)
    }
    func table(_ deal:Bool){
        let activeIDs=book.sheet.places.map(\.id)
        DispatchQueue.global(qos:.userInitiated).async {
            guard let engine=PuffEngine.shared else{return}
            for id in activeIDs {autoreleasepool { _ = engine.maps(id) }}
        }
        let span=landscape ? area.height:area.width
        let depth=min(141,span*0.245,landscape ? area.width*0.21:area.height*0.16)
        let space=landscape ? area.width-depth-10:area.width
        let high=landscape ? area.height:area.height-depth-12
        let bar:CGFloat=landscape ? min(58,max(43,high*0.129)):min(82,max(54,space*0.18))
        let aspect:CGFloat=landscape ? 976.0/640:640.0/804
        let w=min(space,(high-bar)*aspect*1.06)
        let h=min(high-bar,space/aspect*1.065)
        let shift:CGFloat=landscape ? (book.mirror ? 1:-1)*(depth+10)*0.5:0
        let left=area.midX+shift-w/2
        let top=area.minY+(high-h-bar)/2
        let usable=CGRect(x:left,y:top+bar,width:w,height:h)
        pageFrame=usable
        let base=UIView(frame:CGRect(x:left,y:top,width:w,height:h+bar))
        base.backgroundColor=UIColor(hex:0xd6bf98);base.shade(6,0.54)
        base.layer.shadowPath=UIBezierPath(rect:base.bounds).cgPath
        view.addSubview(base)
        stage=base
        let thickness=CALayer()
        thickness.frame=base.bounds.offsetBy(dx:0,dy:2)
        thickness.backgroundColor=UIColor(hex:0x917461).cgColor
        base.layer.addSublayer(thickness)
        let header=WrapperTop(CGRect(x:0,y:0,width:w,height:bar),book.sheet)
        base.addSubview(header)
        let y=bar/2+1
        let albumButton=button(header,"book.closed.fill","My sticker album",26,y){g in
            g.foley.play(.turn);g.isAlbum=true;g.rebuild()
        }
        let hintButton=button(header,"lightbulb.fill","Show a match",w-25,y){$0.hint()}
        let reset=button(header,"arrow.counterclockwise","Restart this puzzle",68,y,42){$0.askReset()}
        for b in [albumButton,hintButton,reset] {
            b.backgroundColor = .clear;b.tintColor=UIColor(hex:0xfff9dc);b.layer.borderWidth=0
            b.shade(1.6,0.65)
        }
        let countFrame=CGRect(x:w-93,y:y-20,width:50,height:40)
        countLabel=label("",14,UIColor.white,countFrame)
        countLabel.font=UIFont.monospacedDigitSystemFont(ofSize:14,weight:.heavy)
        countLabel.shade(1.5,0.85)
        header.addSubview(countLabel);counter()
        zoom=UIScrollView(frame:CGRect(x:0,y:bar,width:w,height:h))
        zoom.maximumZoomScale=3;zoom.minimumZoomScale=1
        zoom.showsVerticalScrollIndicator=false;zoom.showsHorizontalScrollIndicator=false
        zoom.contentInsetAdjustmentBehavior = .never;zoom.delegate=self
        board=ReleasePaper(frame:zoom.bounds)
        board.isOpaque=true;board.contentScaleFactor=UIScreen.main.scale
        zoom.addSubview(board);zoom.contentSize=board.bounds.size;base.addSubview(zoom)
        let earned=book.placed
        for cut in DieBook.shared.sheets[book.page+(landscape ? Sheet.allCases.count:0)] {
            let well=Well(cut,field:board.bounds,wide:landscape,ink:ink)
            slots[cut.id]=well;board.addSubview(well)
            if earned.contains(cut.id) {stick(cut.id)}
        }
        if let canvas=PuffCanvas(self,parent:board) {
            board.addSubview(canvas)
            surface=canvas
        }
        let pressure=TouchDepth()
        pressure.canvas=surface
        pressure.cancelsTouchesInView=false
        pressure.delaysTouchesEnded=false
        board.addGestureRecognizer(pressure)
        let tap=UITapGestureRecognizer(target:self,action:#selector(tapBoard(_:)))
        board.addGestureRecognizer(tap)
        let dbl=UITapGestureRecognizer(target:self,action:#selector(doubleTap(_:)))
        dbl.numberOfTapsRequired=2;board.addGestureRecognizer(dbl)
        let hold=UILongPressGestureRecognizer(target:self,action:#selector(unpeel(_:)))
        hold.minimumPressDuration=0.45;board.addGestureRecognizer(hold)
        let trayRect=landscape
            ? CGRect(x:book.mirror ? area.minX:area.maxX-depth,y:area.minY,width:depth,height:area.height)
            : CGRect(x:area.minX,y:area.maxY-depth,width:area.width,height:depth)
        // The pieces sit directly on the wood. A gradual falloff keeps the
        // loose white edges readable without a separate UI strip.
        let falloff=CAGradientLayer()
        falloff.frame=view.bounds
        falloff.colors=[UIColor.clear.cgColor,UIColor(hex:0x40152b).withAlphaComponent(0.24).cgColor]
        falloff.locations=[0.71,1]
        if landscape {
            falloff.startPoint=CGPoint(x:book.mirror ? 1:0,y:0.5)
            falloff.endPoint=CGPoint(x:book.mirror ? 0:1,y:0.5)
        }
        view.subviews.first?.layer.addSublayer(falloff)
        rail=UIView(frame:trayRect);view.addSubview(rail)
        refill(deal)
        if book.complete {finish(false)}
        #if DEBUG
        if UserDefaults.standard.string(forKey:"inspect")=="completed" {previewSticker(3)}
        #endif
        if book.opened && !book.complete {scheduleFocus()}
        #if DEBUG
        if UserDefaults.standard.string(forKey:"inspect")=="lifting",let item=loose[12] {
            start(12,rail.convert(item.center,to:view))
            move(CGPoint(x:usable.midX+0.12*w,y:usable.minY+0.52*h))
        }
        if UserDefaults.standard.string(forKey:"inspect")=="detail" {
            zoom.zoom(to:CGRect(x:0,y:0,width:w*0.51,height:h*0.51),animated:false)
            projectSheet()
        }
        #endif
    }
    @objc func doubleTap(_ g:UITapGestureRecognizer){
        guard !lock,choice==nil,grabbed==nil else{return}
        if zoom.zoomScale>1.01 {zoom.setZoomScale(1,animated:!reduced)}
        else {magnify(g.location(in:board))}
    }
    func counter(){countLabel.text="\(book.placed.count)/\(book.sheet.places.count)"}
    func scrollViewDidScroll(_ scrollView:UIScrollView) {
        guard scrollView.zoomScale>1,!reduced else{return}
        for piece in stuck.values {
            let p=piece.convert(CGPoint(x:piece.bounds.midX,y:piece.bounds.midY),to:view)
            let t=(p.x+0.31*p.y-pageFrame.minX-0.31*pageFrame.minY)/pageFrame.width
            piece.glint(0.79*(0.61-t)+leaning)
        }
    }
    func scrollViewDidZoom(_ scrollView:UIScrollView){
        projectSheet()
        surface?.updateLighting(leaning,scrollView.zoomScale)
    }
    func scheduleFocus(){
        let token=epoch,group=Set(book.waiting)
        DispatchQueue.main.asyncAfter(deadline:.now()+0.87){[weak self] in
            guard let self=self,self.epoch==token,self.choice==nil,self.zoom.zoomScale==1,
                  !self.lock,Set(self.book.waiting)==group else{return}
            self.frameGroup()
        }
    }
    func frameGroup(){
        guard book.sheet.places.count>=30,!reduced,view.window != nil,!book.complete,grabbed==nil,
              !zoom.isDragging,!zoom.isZooming else{return}
        let region=book.waiting.compactMap{slots[$0]?.frame}.reduce(CGRect.null){$0.union($1)}
        guard !region.isNull else{return}
        let w=board.bounds.width,h=board.bounds.height
        let scale=min(1.75,min(w/(region.width+38),h/(region.height+38)))
        guard scale>1.13 else{return}
        let rect=CGRect(x:(region.midX-w/(2*scale)).clamped(0,w-w/scale),
                        y:(region.midY-h/(2*scale)).clamped(0,h-h/scale),width:w/scale,height:h/scale)
        zoom.zoom(to:rect,animated:true)
    }
    func projectSheet(){
        // Keep the near edge in reach. Only the sheet leans, so the loose
        // pieces can still be picked up in screen coordinates.
        let amount=(!reduced) ? (zoom.zoomScale-1).clamped(0,1):0
        let pitch=amount*0.44
        let distance=max(stage.bounds.height,stage.bounds.width)*1.74
        let fit=1-sin(pitch)*stage.bounds.height/(2*max(1,distance))
        var camera=CATransform3DIdentity
        camera.m34 = -1/max(1,distance)
        camera=CATransform3DRotate(camera,pitch,1,0,0)
        camera=CATransform3DRotate(camera,amount*leaning*0.09,0,1,0)
        // Preserve the projected XY and perspective divide, but composite
        // this plane entirely above the tabletop, including its far edge.
        var plane=CATransform3DScale(camera,fit,fit,1)
        plane.m13=0;plane.m23=0;plane.m31=0;plane.m32=0;plane.m33=1;plane.m34=0
        stage.layer.transform=amount>0 ? plane:CATransform3DIdentity
    }
    func viewForZooming(in scrollView:UIScrollView)->UIView? {board}
    func magnify(_ p:CGPoint){
        let r=CGRect(x:p.x-pageFrame.width/4,y:p.y-pageFrame.height/4,width:pageFrame.width/2,height:pageFrame.height/2)
        zoom.zoom(to:r,animated:!reduced)
    }
}

#if DEBUG
extension Game {
    func demo(){
        // Drive the same pickup, movement, landing and reset functions used by touch.
        let first=book.waiting
        guard book.placed.isEmpty,stuck.isEmpty,!first.isEmpty else{return}
        let token=epoch
        func later(_ delay:Double,_ work:@escaping ()->Void){
            DispatchQueue.main.asyncAfter(deadline:.now()+delay){
                if self.epoch==token {work()}
            }
        }
        func play(_ index:Int){
            if self.lock {later(0.1){play(index)};return}
            guard Set(self.stuck.keys)==self.book.placed,self.book.placed.count==index else{return}
            if index==first.count {
                guard self.surface != nil,self.traySurface != nil,!self.loose.isEmpty else{return}
                later(1.35) {
                    self.restartSheet()
                    guard self.stuck.isEmpty,self.book.placed.isEmpty,!self.loose.isEmpty else{return}
                    DispatchQueue.main.asyncAfter(deadline:.now()+1.3) {
                        let file=URL(fileURLWithPath:NSHomeDirectory()).appendingPathComponent("Documents/placement.ok")
                        try? "placed and cleared".write(to:file,atomically:true,encoding:.utf8)
                    }
                }
                return
            }
            let id=first[index]
            guard let piece=self.loose[id] else{return}
            let a=self.rail.convert(piece.center,to:self.view)
            self.start(id,a)
            for i in 1...52 {
                let u=CGFloat(i)/52
                later(0.92*Double(u)){
                    let target=self.target(id)
                    let m=u*u*(3-2*u)
                    self.move(CGPoint(x:a.x+(target.midX-a.x)*m+22*sin(u * .pi),y:a.y+(target.midY-a.y)*m))
                }
            }
            later(1.02){
                let r=self.target(id)
                self.drop(CGPoint(x:r.midX,y:r.midY))
            }
            later(1.55){play(index+1)}
        }
        later(1.45){play(0)}
    }
}
#endif

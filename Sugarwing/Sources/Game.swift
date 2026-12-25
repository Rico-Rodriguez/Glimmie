import UIKit
import CoreMotion
import AVFoundation

@main final class AppDelegate:UIResponder,UIApplicationDelegate {
    var window:UIWindow?
    func application(_ application:UIApplication,didFinishLaunchingWithOptions options:[UIApplication.LaunchOptionsKey:Any]?=nil)->Bool {
        DispatchQueue.global(qos:.userInitiated).async { _ = PuffEngine.shared; _ = Pulp.stock }
        let w=UIWindow(frame:UIScreen.main.bounds)
        let game=Game()
        game.isAlbum=true
        w.rootViewController=game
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
    weak var preview: UIView?
    var browsingCollection=false
    var starsAtStart=0
    weak var previewSurface: PuffCanvas?
    weak var wrapper:Packet?
    weak var tally:Tally?
    var stage=UIView()
    var board=UIView()
    var zoom=UIScrollView()
    var rail=UIView()
    // The tray's scrolling content (1.25 spec R9): pieces rest at
    // board scale in a single strip inside the rail; the strip
    // slides under a pan when a hand runs wider than the rail.
    var trayContent=UIView()
    var trayShift:CGFloat=0
    var trayExtent:CGFloat=0
    weak var cutLines:CutLines?
    var slots=[Int:Well]()
    var stuck=[Int:Vinyl]()
    var loose=[Int:Vinyl]()
    var trayOrder=[Int]()
    var choice:Int?
    var selected:Vinyl? {choice.flatMap{loose[$0]}}
    var grabbed:Vinyl?
    var parked=[Int:Vinyl]()
    var backingByPiece=[Int:JoinedBacking]()
    var liftedBacking:JoinedBacking?
    var friends=[Int:Vinyl]()
    var toolsBar=UIView()
    private var travel:CADisplayLink?
    private var depart:CFTimeInterval=0
    private var cameraMove: SheetCamera.Move?
    private var applyingPose=false
    private var cameraPose: SheetCamera.Pose {
        SheetCamera.Pose(scale: zoom.zoomScale, offset: zoom.contentOffset)
    }
    private var barHeight:CGFloat=0
    func sourcePiece(_ id:Int)->Vinyl? {loose[id] ?? parked[id]}
    var origin:CGPoint = .zero
    var liftDistance:CGFloat=0
    var liftProgress:CGFloat=0
    var gripTime:CFTimeInterval=0
    var gripStart:CFTimeInterval=0
    var trayPoses=[Int:(CGFloat,CGFloat)]()
    var gripLink:CADisplayLink?
    var gripPoint:CGPoint = .zero
    var directPlacement=false
    var pressPoint:CGPoint = .zero
    var leaning:CGFloat=0
    var pitch:CGFloat=0
    var dragStarted=false
    var peelStep=0
    var peelProgress:CGFloat=0
    var startScale:CGFloat=1
    var gripAngle:CGFloat=0
    var carryTilt:CGFloat=0
    var tiltGoal:CGFloat=0
    var lastRelease:CFTimeInterval=0
    var lock=false
    var lastHint:Int?
    var countLabel=UILabel()
    var isAlbum=false
    var catalogOpen=false
    weak var menuBackdrop:UIView?
    var ceremony:Celebration?
    var ambienceLayer:AmbienceLayer?
    var beeGuide:BeeGuide?
    var newlyScored=false
    var pageFrame:CGRect = .zero
    var epoch=0
    var ink:UIColor {book.sheet.color}
    var reduced:Bool {UIAccessibility.isReduceMotionEnabled}
    override var prefersStatusBarHidden:Bool {true}
    override var prefersHomeIndicatorAutoHidden:Bool {true}
    override func viewDidAppear(_ animated:Bool) {
        super.viewDidAppear(animated)
        foley.resume()
        #if DEBUG
        guard let inspect=UserDefaults.standard.string(forKey:"inspect") else{return}
        DispatchQueue.main.asyncAfter(deadline:.now()+0.4) {
            let path=URL(fileURLWithPath:NSHomeDirectory()).appendingPathComponent("Documents/ready.txt")
            try? inspect.write(to:path,atomically:true,encoding:.utf8)
        }
        #endif
    }
    override func viewDidLoad(){
        super.viewDidLoad()
        view.backgroundColor=UIColor(named:"Maple") ?? UIColor(hex:0xd6905c)
        #if DEBUG
        if let inspect=UserDefaults.standard.string(forKey:"inspect"){
            book=Scrapbook();book.opened = !["cover","tear","demo","sealed"].contains(inspect)
            let pages=["playing":1,"tear":6,"master":3,"detail":3,"eleven":3,"lifting":3,"cover":3,"six":3,"reset":3,"guided":4,"demo":4,"pearl":4,"star":5,"berry":6,"tour":7,"honey":8,"reward":8,"fair":9,"sealed":8,"shelf":4,"prize":8]
            book.enter(pages[inspect] ?? 0)
            isAlbum=inspect=="album" || inspect=="shelf"
            if ["shelf","honey","reward","sealed","prize"].contains(inspect) {book.ribbons=[4]}
            if inspect=="shelf" {book.ribbons=[4,8];book.filled[8]=Set(Sheet.honey.places.map(\.id))}
            if inspect=="fair" {book.ribbons=[4,5,8]}
            if ["prize","reward","fair"].contains(inspect) {
                book.filled[book.page]=Set(book.sheet.places.map(\.id))
                book.ribbons.insert(book.page)
                let score = SheetScore(stickers:book.placed.count, usedHint:false, unlocked:nil)
                book.scores = [book.page:score]
                book.bestScores = [book.page:score.total]
                book.award(Array(book.placed.sorted().prefix(3)))
            }
            let n=inspect=="completed" ? 8:inspect=="playing" ? 5:0
            if n>0 {book.filled[book.page]=Set(book.sheet.places.prefix(n).map(\.id))}
            if inspect=="honey" {
                let hands=book.groups?[book.page] ?? []
                book.filled[book.page]=Set(hands.prefix(4).flatMap{$0})
            }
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
        NotificationCenter.default.addObserver(self,selector:#selector(resumeAudio(_:)),name:UIApplication.didBecomeActiveNotification,object:nil)
        NotificationCenter.default.addObserver(self,selector:#selector(resumeAudio(_:)),name:AVAudioSession.interruptionNotification,object:nil)
        NotificationCenter.default.addObserver(self,selector:#selector(suspend),name:UIApplication.willResignActiveNotification,object:nil)
        NotificationCenter.default.addObserver(self,selector:#selector(tilt),name:UIApplication.didBecomeActiveNotification,object:nil)
        NotificationCenter.default.addObserver(self,selector:#selector(tilt),name:UIAccessibility.reduceMotionStatusDidChangeNotification,object:nil)
    }
    @objc func resumeAudio(_ notification:Notification){
        if notification.name==AVAudioSession.interruptionNotification,
           (notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt) != AVAudioSession.InterruptionType.ended.rawValue {return}
        if UIApplication.shared.applicationState == .active {foley.resume()}
    }
    @objc func suspend(){
        motion.stopAccelerometerUpdates();foley.suspend()
        if grabbed != nil {rebuild()}
    }
    @objc func tilt(){
        motion.stopAccelerometerUpdates()
        guard motion.isAccelerometerAvailable,!reduced else{return}
        motion.accelerometerUpdateInterval=1/30
        var dx:CGFloat=0, dy:CGFloat=0
        var baseline: Double?
        var orientation: UIInterfaceOrientation?
        motion.startAccelerometerUpdates(to:.main){[weak self] reading,_ in
            guard let self=self,let a=reading?.acceleration else{return}
            let o=self.view.window?.windowScene?.interfaceOrientation
            let x=o == .landscapeLeft ? a.y:(o == .landscapeRight ? -a.y:(o == .portraitUpsideDown ? -a.x:a.x))
            let y=o == .landscapeLeft ? -a.x:(o == .landscapeRight ? a.x:(o == .portraitUpsideDown ? -a.y:a.y))
            if orientation != o || baseline == nil { orientation = o; baseline = y }
            dx += 0.21 * (CGFloat(x).clamped(-0.85,0.85) - dx)
            dy += 0.21 * (CGFloat(y - (baseline ?? y)).clamped(-0.65,0.65) - dy)
            self.leaning=dx;self.pitch=dy
            if let focus=self.previewSurface {focus.updateLighting(dx,1);return}
            if let packet=self.wrapper, !self.book.opened {
                packet.shine(dx)
                return
            }
            if !self.stuck.isEmpty {self.surface?.updateLighting(dx,self.zoom.zoomScale)}
            self.traySurface?.updateLighting(dx,1)
            for tile in self.parked.values { tile.cap?.updateLighting(dx,self.zoom.zoomScale) }
            for tile in self.friends.values { tile.cap?.updateLighting(dx,1) }
            if self.zoom.zoomScale>1.01 && self.grabbed==nil && !self.lock {self.scrollViewDidScroll(self.zoom)}
            let flat:[Vinyl]=self.zoom.zoomScale>1.01 ? []:Array(self.stuck.values)
            for piece in flat+Array(self.loose.values)+Array(self.parked.values) {
                self.lightPiece(piece)
            }
        }
    }
    // Parked faces live in separate pickup views. Use a common light
    // in screen space so their reflections continue through a lift.
    func lightPiece(_ piece:Vinyl) {
        guard !reduced else{return}
        let p=piece.convert(CGPoint(x:piece.bounds.midX,y:piece.bounds.midY),to:view)
        let phase=(p.x-area.midX+0.32*(p.y-area.midY))/max(1,area.width)
        piece.glint(leaning*0.96-phase*0.68)
    }
    override func viewDidLayoutSubviews(){
        super.viewDidLayoutSubviews()
        let rect=view.safeAreaLayoutGuide.layoutFrame.insetBy(dx:0,dy:5)
        if size != view.bounds || area != rect {
            area=rect;size=view.bounds
            rebuild()
        }
    }
    func rebuild(deal:Bool=false){
        guard area.width>150,area.height>150 else{return}
        ceremony?.cancel();ceremony=nil;newlyScored=false
        stopCamera();stopLift();epoch+=1;browsingCollection=false
        zoom.delegate=nil
        surface=nil;traySurface=nil
        view.subviews.forEach{$0.removeFromSuperview()}
        choice=nil;lastHint=nil;grabbed=nil;dragStarted=false;lock=false
        ambienceLayer=nil;beeGuide=nil;Ambience.current=nil
        backingByPiece=[:];liftedBacking=nil
        slots=[:];stuck=[:];loose=[:];trayOrder=[];parked=[:];friends=[:]
        // Sheet sample: the Honey Hollow sheet lies on its own
        // themed table (painted wood, honey at the edges) instead
        // of the shared maple desk. The painted table is finished
        // art, so it takes neither the maple relight nor the stain.
        let honeyTable = book.page == Sheet.honey.rawValue ? AuthoredArt.tableHoney:nil
        let wood=UIImageView(image:honeyTable ?? Art.desk)
        if honeyTable == nil {
            StudioPrint.illuminate(Art.desk,as:.maple,key:"maple") { [weak wood] lit in wood?.image=lit }
        }
        wood.contentMode = .scaleAspectFill;wood.frame=view.bounds
        view.addSubview(wood)
        if honeyTable == nil {
            let stain=CAGradientLayer()
            stain.frame=wood.bounds
            stain.colors=[0x873f24,0x67260f,0x371314].map{UIColor(hex:$0).withAlphaComponent(0.31).cgColor}
            wood.layer.addSublayer(stain)
        }
        if isAlbum {album();return}
        if !book.opened {
            table(false)
            // Paint the physical liner and header before the tear, while
            // the packet is stationary. No extra packs are decoded.
            board.layer.displayIfNeeded()
            board.subviews.first?.layer.displayIfNeeded()
            stage.isHidden=true;rail.isHidden=true;toolsBar.isHidden=true;tally?.isHidden=true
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
            self.foley.play(.tick)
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
        let packet=Packet(CGRect(x:area.midX-w/2,y:area.midY-h/2,width:w,height:h),page:book.page)
        wrapper=packet
        foley.play(.swish)
        packet.tearStarted={[weak self] in self?.foley.play(.tear)}
        packet.onGrip={[weak self] in self?.foley.prepareGrip()}
        packet.ripped={[weak self] force in self?.foley.play(.foil, weight:0.12+0.34*force, speed:0.82+0.44*force)}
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
            // Simulate irregular finger samples, including a brief pause.
            let path:[CGFloat]=[0,0.02,0.08,0.15,0.24,0.33,0.41,0.41,0.52,0.67,0.80,0.92,1]
            for (i,t) in path.enumerated() {
                DispatchQueue.main.asyncAfter(deadline:.now()+1.2+Double(i)*0.052){[weak packet] in
                    let p=CGPoint(x:w*(0.04+t*0.85),y:h*(0.135-0.09*sin(t*CGFloat.pi)))
                    if i==0 {packet?.begin(p)} else {packet?.pull(p)}
                }
            }
        }
        #endif
        soundButton(area.maxX-23,area.minY+24)
        button(view,"book.fill","Album",area.minX+23,area.minY+24){g in g.goHome()}
    }
    func openPack(_ packet:Packet){
        book.opened=true
        if book.unsealed==nil {book.unsealed=[]}
        let openedPage=book.page
        book.unsealed?.insert(openedPage)
        foley.endTear()
        book.save();foley.play(.release,weight:0.7)
        // The sheet was laid out while the pouch was sealed. Avoid
        // decoding or painting puzzle pieces on the last frame of a rip.
        for child in view.subviews where child is UIButton {child.removeFromSuperview()}
        // Frame the first hand under the sealed wrapper. The reveal then
        // needs only one transform while the packet and stickers part.
        frameGroup(entry:true)
        if let backdrop=menuBackdrop {
            UIView.animate(withDuration:reduced ? 0:0.24){backdrop.alpha=0}completion:{_ in backdrop.removeFromSuperview()}
        }
        stage.isHidden=false;rail.isHidden=false;toolsBar.isHidden=false;tally?.isHidden=false
        let token=epoch
        guard !reduced,UIView.areAnimationsEnabled else{packet.removeFromSuperview();return}
        // The playable sheet is behind the foil. It comes up through the
        // mouth while the empty sleeve and torn ribbon go their own ways.
        lock=true
        packet.isUserInteractionEnabled=false
        let end=stage.center
        let fit=min(packet.bounds.width*0.87/board.bounds.width,packet.bounds.height*0.73/(board.bounds.height+barHeight))
        stage.transform=CGAffineTransform(scaleX:fit,y:fit)
        stage.center=packet.center.offset(0,packet.bounds.height*0.04)
        toolsBar.alpha=0;rail.alpha=0;stage.isUserInteractionEnabled=false
        packet.discard()
        if !book.complete {
            view.bringSubviewToFront(rail)
            UIView.animate(withDuration:0.18) { self.rail.alpha = 1 }
            dealFromPacket(packet.center.offset(0, -packet.bounds.height * 0.27))
        }
        // One continuous expansion with the tray attached to the desk.
        UIView.animate(withDuration:0.79,delay:0,options:.curveEaseOut,animations:{
            self.stage.center=end
            self.stage.transform = .identity
        }){_ in
            guard self.epoch==token else{return}
            self.foley.play(.reveal)
            self.lock=false;self.stage.isUserInteractionEnabled=true;self.rail.alpha=1
            UIView.animate(withDuration:0.22){self.toolsBar.alpha=1}
            #if DEBUG
            if UserDefaults.standard.string(forKey:"inspect")=="demo" {self.demo()}
            #endif
        }
    }
    func restartSheet(){
        book.resetCurrent()
        book.save()
        foley.play(.turn)
        transition(deal:true)
    }
    func table(_ deal:Bool){
        starsAtStart=book.stars
        let activeIDs=book.sheet.places.map{Mould.key(book.art($0.id),wide:landscape)}
        DispatchQueue.global(qos:.userInitiated).async {
            guard let engine=PuffEngine.shared else{return}
            for id in activeIDs {autoreleasepool { _ = engine.maps(id) }}
        }
        let span=landscape ? area.height:area.width
        let crowded=book.groups?[book.page]?.contains(where:{$0.count>=5}) == true
        let depth=crowded ? min(242,span*0.51,landscape ? area.width*0.26:area.height*0.245)
                          : min(176,span*0.335,landscape ? area.width*0.23:area.height*0.19)
        let inset:CGFloat=landscape ? 48:50
        let space=landscape ? area.width-depth-10:area.width
        let high=landscape ? area.height-inset:area.height-depth-inset-12
        let aspect:CGFloat=landscape ? 976.0/640:1
        // 1.25 spec R10: the sheet takes the full safe width; the
        // old 6pt breathing room on each side is gone.
        let w=min(space,high/(1/aspect+(landscape ? 0.085:0.174)))
        let h=w/aspect
        let bar=min(86,w*(landscape ? 0.085:0.174))
        barHeight=bar
        let shift:CGFloat=landscape ? (book.mirror ? 1:-1)*(depth+10)*0.5:0
        let usable=CGRect(x:area.midX+shift-space/2,y:area.minY+inset,width:space,height:high)
        pageFrame=usable

        // The entire printed sheet, including its header and shadow, moves
        // across the desk. The controls and rack are in screen coordinates.
        // Keep sheet coordinates in screen points, but clip moving paper
        // at the wood lip. A pan can't put a piece behind a control.
        let viewport=usable.insetBy(dx:landscape ? -3:0,dy:0)
        stage=UIView(frame:viewport)
        stage.bounds=viewport
        stage.clipsToBounds=true
        view.addSubview(stage)
        // Sheet sample: no backdrop covers the desk any more. The
        // sheet lies directly on the table Game.rebuild laid down
        // (the themed honey table for Honey Hollow, the shared
        // maple desk for every other sheet).
        zoom=UIScrollView(frame:view.bounds)
        zoom.delaysContentTouches=false
        zoom.maximumZoomScale=3;zoom.minimumZoomScale=1
        zoom.showsVerticalScrollIndicator=false;zoom.showsHorizontalScrollIndicator=false
        zoom.contentInsetAdjustmentBehavior = .never
        let mx=usable.width*0.30,my=usable.height*0.29
        zoom.contentInset=UIEdgeInsets(top:usable.minY+my+bar*3,left:usable.minX+mx,
                                       bottom:size.maxY-usable.maxY+my,right:size.maxX-usable.maxX+mx)
        let index = book.sheet.rawValue + (landscape ? Sheet.allCases.count : 0)
        let paper = ReleasePaper(frame: CGRect(x:0,y:0,width:w,height:h))
        paper.design=PackDesign(book.page)
        paper.layout=index
        let field = paper.bounds.insetBy(dx:0,dy:0)
        board = paper
        board.isOpaque=true;board.contentScaleFactor=UIScreen.main.scale
        board.shade(5,0.49)
        board.layer.shadowPath=UIBezierPath(rect:CGRect(x:0,y:-bar,width:w,height:h+bar)).cgPath
        board.layer.masksToBounds=false
        zoom.addSubview(board);zoom.contentSize=board.bounds.size;stage.addSubview(zoom)
        // Sheet sample: no shelf, no frame ring, no deepened
        // cast shadow. The board is a sheet of paper on the table
        // and keeps the soft shadow board.shade gave it above.
        let header=WrapperTop(CGRect(x:0,y:-bar,width:w,height:bar),page:book.page)
        board.addSubview(header)
        countLabel=label("",min(12,bar*0.21),UIColor(hex:0xfff0c4),CGRect(x:w-bar*1.10,y:0,width:bar,height:bar))
        countLabel.font=UIFont.monospacedDigitSystemFont(ofSize:min(12,bar*0.188),weight:.heavy)
        countLabel.shade(1.5,0.85)
        header.addSubview(countLabel);counter()
        let toolsFrame=landscape
            ? CGRect(x:area.midX+shift-space/2,y:area.minY,width:space,height:48)
            : CGRect(x:area.minX,y:area.minY,width:area.width,height:48)
        toolsBar=UIView(frame:toolsFrame);view.addSubview(toolsBar)
        let back=button(toolsBar,"arrow.left","My sticker album",25,24){g in
            g.goHome()
        }
        let bulb=button(toolsBar,"lightbulb","Show a match",toolsFrame.width-25,24){$0.hint()}
        for b in [back,bulb] {
            b.tintColor=UIColor(hex:0x412d58);b.layer.borderWidth=1
            b.layer.borderColor=UIColor.white.cgColor;b.shade(2.7,0.51)
        }
        zoom.delegate=self
        overview(false)
        // The cut-line overlay (1.25 spec R7) sits over the placed
        // stickers and under the living canvas; stick() keeps it
        // in front of each new placement.
        let cuts=CutLines(frame:paper.bounds)
        board.addSubview(cuts);cutLines=cuts
        let earned=book.placed
        for cut in DieBook.shared.sheets[index] {
            let well=Well(cut,field:field,sheet:PrintFit.layout(page:book.page,wide:landscape),ink:ink)
            slots[cut.id]=well;board.addSubview(well)
            if earned.contains(cut.id) {stick(cut.id)}
        }
        // A themed sheet gets its living layer under the stickers and its
        // bee. Sealed packets and unthemed sheets skip this entirely.
        Ambience.current = book.opened ? Ambience.forPage(book.page):nil
        if book.opened,let ambience=Ambience.forPage(book.page) {
            let layer=AmbienceLayer(ambience:ambience,frame:board.bounds)
            board.insertSubview(layer,at:0)
            ambienceLayer=layer
            layer.setProgress(CGFloat(book.placed.count)/CGFloat(max(1,book.sheet.places.count)),animated:false)
            beeGuide=BeeGuide(game:self,board:board)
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
        tap.delegate=self;dbl.delegate=self;hold.delegate=self
        let trayRect=landscape
            ? CGRect(x:book.mirror ? area.minX:area.maxX-depth,y:area.minY,width:depth,height:area.height)
            : CGRect(x:area.minX,y:area.maxY-depth,width:area.width,height:depth)
        rail=UIView(frame:trayRect)
        let shade=CALayer()
        if landscape {
            let edge=book.mirror ? trayRect.maxX+7:trayRect.minX-7
            shade.frame=CGRect(x:(book.mirror ? 0:edge)-trayRect.minX,y:-trayRect.minY,
                               width:book.mirror ? edge:size.width-edge,height:size.height)
        } else {
            shade.frame=CGRect(x:-trayRect.minX,y:-7,width:size.width,height:size.height-trayRect.minY+7)
        }
        shade.backgroundColor=UIColor(hex:0x341820).withAlphaComponent(0.39).cgColor
        rail.layer.addSublayer(shade)
        let lip=CALayer()
        lip.backgroundColor=UIColor(hex:0xffdba2).withAlphaComponent(0.47).cgColor
        let wood=shade.frame
        lip.frame=landscape
            ? CGRect(x:book.mirror ? wood.maxX-1:wood.minX,y:wood.minY,width:1,height:wood.height)
            : CGRect(x:wood.minX,y:wood.minY,width:wood.width,height:1)
        rail.layer.addSublayer(lip)
        view.addSubview(rail)
        trayContent=UIView(frame:rail.bounds)
        rail.addSubview(trayContent)
        let trayPan=UIPanGestureRecognizer(target:self,action:#selector(trayPan(_:)))
        trayPan.delegate=self
        trayPan.cancelsTouchesInView=false
        rail.addGestureRecognizer(trayPan)
        refill(deal)
        if book.complete {finish(false)}
        #if DEBUG
        if UserDefaults.standard.string(forKey:"inspect")=="prize" {browsingCollection=true;previewSticker(68)}
        #endif
        #if DEBUG
        if UserDefaults.standard.string(forKey:"inspect")=="completed" {previewSticker(book.art(3))}
        #endif
        if book.opened && !book.complete {frameGroup(entry:true)}
        #if DEBUG
        if UserDefaults.standard.string(forKey:"inspect")=="lifting",let item=loose[12] {
            start(12,item.convert(CGPoint(x:item.bounds.midX,y:item.bounds.midY),to:view))
            move(CGPoint(x:usable.midX+0.12*w,y:usable.minY+0.52*h))
        }
        if UserDefaults.standard.string(forKey:"inspect")=="detail" {
            zoom.zoom(to:CGRect(x:0,y:0,width:w*0.51,height:h*0.51),animated:false)
        }
        #endif
    }
    @objc func doubleTap(_ g:UITapGestureRecognizer){
        guard !lock,choice==nil,grabbed==nil,!touchesParked(g) else{return}
        if zoom.zoomScale>1.01 {overview(true)}
        else {magnify(g.location(in:board))}
    }
    func counter(){countLabel.text="\(book.placed.count)/\(book.sheet.places.count)"}
    func scrollViewDidScroll(_ scrollView:UIScrollView) {
        guard !applyingPose,!reduced else{return}
        if !stuck.isEmpty {surface?.updateLighting(leaning,scrollView.zoomScale)}
        for tile in parked.values { tile.cap?.updateLighting(leaning,scrollView.zoomScale) }
        for piece in stuck.values {lightPiece(piece)}
    }
    func scrollViewDidZoom(_ scrollView:UIScrollView){
        guard !applyingPose,!stuck.isEmpty else{return}
        surface?.updateLighting(leaning,scrollView.zoomScale)
    }
    func stopCamera(){
        travel?.invalidate();travel=nil;cameraMove=nil
    }
    func scrollViewWillBeginDragging(_ scrollView:UIScrollView){stopCamera()}
    func scrollViewWillBeginZooming(_ scrollView:UIScrollView,with view:UIView?){
        if scrollView.pinchGestureRecognizer?.state == .began {stopCamera()}
    }
    private func applyCamera(_ pose: SheetCamera.Pose) {
        // A zoom can also change contentOffset. Commit both coordinates
        // together so the liner never presents the intermediate origin.
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        applyingPose=true
        defer {
            applyingPose=false
            scrollViewDidScroll(zoom)
            CATransaction.commit()
        }
        if abs(zoom.zoomScale-pose.scale)>0.0001 { zoom.setZoomScale(pose.scale, animated: false) }
        zoom.contentOffset = pose.offset
    }
    private func pan(_ scale:CGFloat,_ point:CGPoint,animated:Bool,duration:Double?=nil){
        stopCamera()
        let target = SheetCamera.Pose(scale: scale, offset: point)
        let current = cameraPose
        guard animated, !reduced, UIView.areAnimationsEnabled, view.window != nil,
              abs(scale-current.scale) > 0.001 || point.distance(current.offset) > 1 else {
            applyCamera(target)
            return
        }
        cameraMove = SheetCamera.Move(from: current, to: target, field: pageFrame, duration:duration)
        depart = CACurrentMediaTime()
        let link = CADisplayLink(target:self,selector:#selector(track(_:)))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        travel = link
        link.add(to:.main,forMode:.common)
    }
    @objc private func track(_ link:CADisplayLink){
        guard let move = cameraMove, !zoom.isTracking, grabbed == nil else { stopCamera(); return }
        let progress = CGFloat((link.targetTimestamp-depart) / move.duration)
        applyCamera(move.sample(progress))
        if progress >= 1 { stopCamera() }
    }
    // Slide the tray strip (1.25 spec R9). Pickup touches never
    // reach this recogniser (the delegate's shouldReceive already
    // excludes them), and a carried piece freezes the strip.
    @objc func trayPan(_ g:UIPanGestureRecognizer){
        guard grabbed==nil else{return}
        let t=g.translation(in:rail)
        g.setTranslation(.zero,in:rail)
        let span=landscape ? rail.bounds.height:rail.bounds.width
        let lo=min(0,span-trayExtent)
        trayShift=(trayShift+(landscape ? t.y:t.x)).clamped(lo,0)
        applyTrayShift()
    }
    func applyTrayShift(){
        if landscape {trayContent.frame.origin.y=trayShift}
        else {trayContent.frame.origin.x=trayShift}
        traySurface?.setNeedsDisplay()
    }
    func overview(_ animated:Bool){
        let reserve:CGFloat=book.complete && !landscape ? 82:0
        // 1.25 spec R10: portrait fits the sheet to the width of
        // the play area, not the height; the sheet runs long and
        // the camera travels it. Landscape keeps its fit.
        let scale=landscape
            ? min(1,(pageFrame.height-reserve)/(board.bounds.height+barHeight))
            : min(1,pageFrame.width/board.bounds.width)
        zoom.minimumZoomScale=min(1,scale)
        let at=CGPoint(x:board.bounds.midX*scale-pageFrame.midX,
                       y:(board.bounds.midY-barHeight/2)*scale-pageFrame.midY-reserve/2)
        pan(scale,at,animated:animated,duration:0.6)
    }
    func frameGroup(region requested:CGRect?=nil,animated:Bool=true,entry:Bool=false){
        guard !book.complete,grabbed==nil,!zoom.isDragging,!zoom.isZooming else{return}
        if requested==nil && view.window==nil {return}
        var region=requested ?? groupRect(book.waiting)
        if requested==nil {
            // A resumed game can have work parked away from its targets.
            for tile in parked.values {region=region.union(tile.convert(tile.bounds,to:board))}
        }
        guard !region.isNull else{return}
        let camera = SheetCamera(field: pageFrame, sheet: board.bounds.size, header: barHeight)
        let preferred=SheetCamera.playScale(for:book.sheet.places.count)
        let keep = requested == nil && !book.placed.isEmpty && zoom.zoomScale<=preferred+0.01 ? cameraPose:nil
        let target = camera.focus(on: region, preferred: preferred, keeping: keep)
        if entry && !reduced {
            pan(1.08,CGPoint(x:board.bounds.midX*1.08-pageFrame.midX,y:-pageFrame.minY-barHeight*1.08),animated:false)
        }
        pan(target.scale, target.offset, animated:animated,duration:entry ? 0.40:nil)
    }
    func viewForZooming(in scrollView:UIScrollView)->UIView? {board}
    func magnify(_ p:CGPoint){
        let scale:CGFloat=2
        pan(scale,CGPoint(x:p.x*scale-pageFrame.midX,y:p.y*scale-pageFrame.midY),animated:true)
    }
}

#if DEBUG
extension Game {
    func demo(){
        guard book.sheet == .pearl,book.placed.isEmpty,Set(book.waiting)==[32,33] else{return}
        let token=epoch
        func later(_ delay:Double,_ work:@escaping ()->Void) {
            DispatchQueue.main.asyncAfter(deadline:.now()+delay) {
                if self.epoch==token {work()}
            }
        }
        // Show the simulated fingertip in the CI recording only.
        let finger=UIView(frame:CGRect(x:0,y:0,width:32,height:32))
        finger.isUserInteractionEnabled=false
        finger.layer.cornerRadius=16
        finger.layer.borderWidth=2
        finger.layer.borderColor=UIColor.white.cgColor
        finger.backgroundColor=UIColor(hex:0x402b51).withAlphaComponent(0.35)
        finger.shade(2,0.45)
        func touch(_ point:CGPoint) {
            if finger.superview==nil {self.view.addSubview(finger)}
            finger.center=point
            self.move(point)
        }
        // Exercise pickup, a wrong drop, joining, carrying either member
        // and finally scoring both stickers with a single landing.
        func drag(_ id:Int,_ shift:CGPoint,_ completion:@escaping ()->Void) {
            guard let tile=self.sourcePiece(id),!self.lock else{return}
            let p=tile.convert(CGPoint(x:tile.bounds.midX,y:tile.bounds.midY),to:self.view)
            let r=self.target(id)
            self.start(id,p)
            let q=CGPoint(x:r.midX+shift.x,y:r.midY+shift.y+self.liftDistance)
            for i in 1...56 {
                let u=CGFloat(i)/56
                later(1.02*Double(u)){
                    let m=u*u*(3-2*u)
                    touch(CGPoint(x:p.x+(q.x-p.x)*m+22*sin(u * .pi),y:p.y+(q.y-p.y)*m))
                }
            }
            later(1.07){finger.removeFromSuperview();self.drop(q)}
            later(2.04){
                NSLog("Demo %d target %@ loose %@ parked %@ placed %@",id,String(describing:q),
                      String(describing:self.loose.keys.sorted()),String(describing:self.parked.keys.sorted()),
                      String(describing:self.book.placed.sorted()))
                completion()
            }
        }
        // Continue through the real placement and deal paths to verify
        // that the completed sheet and tally appear together.
        func finishDemo() {
            guard !self.lock else { later(0.12,finishDemo);return }
            if self.book.complete {
                guard self.book.score?.total == 1634, self.book.score?.linkBonus == 50, self.tally?.superview === self.view,
                      self.stuck.count == 12, self.book.stars == 1 else {return}
                later(6.9) {
                    guard self.ceremony==nil,self.rail.alpha==1 else{return}
                    let file=URL(fileURLWithPath:NSHomeDirectory()).appendingPathComponent("Documents/placement.ok")
                    try? "joined, carried, placed and scored".write(to:file,atomically:true,encoding:.utf8)
                }
                return
            }
            guard let id = self.book.waiting.first, let tile = self.loose[id] else {return}
            let start = tile.convert(CGPoint(x:tile.bounds.midX,y:tile.bounds.midY),to:self.view)
            let target = self.target(id)
            self.start(id,start)
            let end = CGPoint(x:target.midX,y:target.midY+self.liftDistance)
            for frame in 1...21 {
                let t = CGFloat(frame)/21
                later(0.39*Double(t)) {
                    let u = t*t*(3-2*t)
                    touch(start.offset((end.x-start.x)*u,(end.y-start.y)*u))
                }
            }
            later(0.41) { finger.removeFromSuperview();self.drop(end) }
            later(0.91) {
                guard self.book.placed.contains(id) else {return}
                if self.travel != nil { later(0.55,finishDemo) } else { finishDemo() }
            }
        }
        // Check the two collision outcomes in the recorded playthrough.
        func nearCollision() {
            if self.travel != nil {later(0.1,nearCollision);return}
            drag(34,CGPoint(x:-0.55*self.target(34).width,y:0)){
                guard self.parked[34] != nil,self.stuck.count==2 else{return}
                drag(34,.zero) {
                    guard self.stuck[34] != nil else{return}
                    finishDemo()
                }
            }
        }
        // Park the entire pair on paper, including the lower member's
        // clear rim. Leave room to pick either member up again.
        let pair=target(32).union(target(33))
        let dy=min(pageFrame.height*0.27,pageFrame.maxY-pair.maxY-24)
        let middle=CGPoint(x:pageFrame.width*0.06,y:dy)
        func joinPair() {
            drag(33,middle){
                guard self.members(33).count==2,self.stuck.isEmpty else{return}
                drag(32,CGPoint(x:middle.x+16,y:middle.y-32)){
                    guard self.members(32).count==2,self.book.placed.isEmpty else{return}
                    // The pair travels freely and seats together on release.
                    drag(33,CGPoint(x:-22,y:15)){
                        guard self.book.placed==[32,33],self.stuck.count==2,self.loose.count==3,self.parked.isEmpty else{return}
                        nearCollision()
                    }
                }
            }
        }
        later(1.12){
            guard self.zoom.zoomScale>1.2 else{return}
            drag(32,middle){
                guard self.parked[32] != nil,self.stuck.isEmpty else{return}
                let a=self.target(32),b=self.target(33)
                drag(33,middle.offset(a.midX-b.midX,a.midY-b.midY)){
                    guard self.parked.count==1,self.loose[33]?.isHidden==false else{return}
                    joinPair()
                }
            }
        }
    }
}
#endif

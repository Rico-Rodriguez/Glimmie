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
        if FittedPrint.handOnly {
            // A cold launch always deals the same connected hand. Keep the
            // proof's preferences but never write into the player's album.
            let honey=Sheet.honey.rawValue
            game.book.enter(honey)
            game.book.resetCurrent()
            game.book.printing?[honey]=0
            game.book.groups?[honey]=nil
            game.book.prepare()
            // Joining the hand earns foil. Start the next material check
            // on the plain faces, without touching any other awards.
            let proofArt=game.book.currentHand.map {game.book.art($0)}
            game.book.gilded?.subtract(proofArt)
            game.isAlbum=false
        }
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
    weak var route:DeckRoute?
    weak var tableRunner:UIImageView?
    private var travel:CADisplayLink?
    private var depart:CFTimeInterval=0
    private var glideClock=SheetCamera.GlideClock()
    private var cameraMove: SheetCamera.Move?
    private var applyingPose=false
    private var cameraPose: SheetCamera.Pose {
        SheetCamera.Pose(scale: zoom.zoomScale, offset: zoom.contentOffset)
    }
    private var barHeight:CGFloat=0
    func sourcePiece(_ id:Int)->Vinyl? {loose[id] ?? parked[id]}
    var origin:CGPoint = .zero
    var liftDistance:CGFloat=0
    var directPlacement=false
    var pressPoint:CGPoint = .zero
    var leaning:CGFloat=0
    var pitch:CGFloat=0
    var dragStarted=false
    var peelProgress:CGFloat=0
    var lock=false
    var lastHint:Int?
    var countLabel=UILabel()
    var pendingUnlock:Int?
    weak var hintButton:UIButton?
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
            for tile in self.friends.values {
                tile.cap?.updateLighting(dx,1)
                if self.slots[tile.id]?.fitted != nil {self.lightPiece(tile)}
            }
            if let tile=self.grabbed,self.slots[tile.id]?.fitted != nil {self.lightPiece(tile)}
            // A held sticker and its seated neighbours share the light,
            // even while a drag prevents camera movement.
            let lightAll=self.zoom.zoomScale<=1.01 || (self.grabbed==nil && !self.lock)
            for piece in self.stuck.values where lightAll || self.slots[piece.id]?.fitted != nil {
                self.lightPiece(piece)
            }
            for piece in self.loose.values {self.lightPiece(piece)}
            for piece in self.parked.values {self.lightPiece(piece)}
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
        stopCamera();epoch+=1;browsingCollection=false
        zoom.delegate=nil
        surface=nil;traySurface=nil
        view.subviews.forEach{$0.removeFromSuperview()}
        choice=nil;lastHint=nil;grabbed=nil;dragStarted=false;lock=false
        ambienceLayer=nil;beeGuide=nil;Ambience.current=nil
        backingByPiece=[:];liftedBacking=nil
        slots=[:];stuck=[:];loose=[:];trayOrder=[];parked=[:];friends=[:]
        route=nil;tableRunner=nil
        if !isAlbum,let theme=DeckScene(page:book.page) {
            tableRunner=theme.table(in:view,wide:landscape,mirror:book.mirror)
        } else {
            let wood=UIImageView(image:Art.desk)
            wood.contentMode = .scaleAspectFill
            wood.frame=view.bounds
            wood.transform=CGAffineTransform(scaleX:-1,y:1)
            let stain=CALayer()
            stain.backgroundColor=UIColor(hex:0x8c301f).withAlphaComponent(0.41).cgColor
            stain.frame=wood.bounds
            wood.layer.addSublayer(stain)
            view.addSubview(wood)
        }
        foley.scene(isAlbum ? nil:book.page)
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
        b.backgroundColor=UIColor(hex:0xfffdf7);b.tintColor=UIColor(hex:0x2b2b4f)
        b.layer.cornerRadius=d*0.32;b.layer.cornerCurve = .continuous
        b.layer.borderWidth=2;b.layer.borderColor=UIColor.white.cgColor
        b.shade(2.7);b.accessibilityLabel=name
        b.addAction(UIAction{[weak self] _ in
            guard let self=self,self.grabbed==nil,!self.lock else{return}
            self.foley.play(.tick)
            action(self)
        },for:.touchUpInside)
        parent.addSubview(b)
        return b
    }
    func cover(){
        let packet=Packet(shelfFocusFrame,page:book.page)
        wrapper=packet
        packet.tearStarted={[weak self] in
            guard let self else{return}
            self.foley.play(.tear)
            for child in self.view.subviews where child is UIButton {
                UIView.animate(withDuration:self.reduced ? 0:0.15){child.alpha=0}
            }
        }
        packet.onGrip={[weak self] in self?.foley.prepareGrip()}
        packet.ripped={[weak self] force in self?.foley.play(.foil, weight:0.12+0.34*force, speed:0.82+0.44*force)}
        packet.opened={[weak self,weak packet] in
            guard let self=self,let packet=packet,packet.superview != nil else{return}
            self.openPack(packet)
        }
        view.addSubview(packet)
        if menuBackdrop==nil {packetControls(packet)}
        #if DEBUG
        let w=packet.bounds.width,h=packet.bounds.height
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
    }
    func openPack(_ packet:Packet){
        book.opened=true
        if book.unsealed==nil {book.unsealed=[]}
        let openedPage=book.page
        book.unsealed?.insert(openedPage)
        foley.endTear()
        book.save()
        foley.play(.release,weight:0.7)
        if !book.complete {foley.play(.deal)}
        for child in view.subviews where child is UIButton {child.removeFromSuperview()}
        let animated = !reduced && UIView.areAnimationsEnabled
        if let backdrop=menuBackdrop {
            menuBackdrop=nil
            UIView.animate(withDuration:animated ? 0.23:0){backdrop.alpha=0}completion:{_ in backdrop.removeFromSuperview()}
        }
        stage.isHidden=false
        rail.isHidden=book.complete
        toolsBar.isHidden=book.complete
        tally?.isHidden=false
        guard animated else {
            packet.removeFromSuperview()
            lock=false
            return
        }

        // table(false) already positioned the opening hand. Lift the
        // clipped viewport through the seam, leaving the tray on the desk.
        let token=epoch
        lock=true
        packet.isUserInteractionEnabled=false
        let end=stage.center
        let h=packet.bounds.height
        let fit=min(packet.bounds.width*0.87/stage.bounds.width,h*0.73/stage.bounds.height)
        stage.transform=CGAffineTransform(scaleX:fit,y:fit)
        stage.center=packet.center.offset(0,h*0.04)
        toolsBar.alpha=0
        rail.alpha=0
        tally?.alpha=0
        stage.isUserInteractionEnabled=false
        packet.discard()
        if !book.complete {
            dealFromPacket(packet.center.offset(0,-h*0.365))
            UIView.animate(withDuration:0.22,delay:0.12,options:.curveEaseOut){self.rail.alpha=1}
        }
        UIView.animateKeyframes(withDuration:0.73,delay:0,options:.calculationModeCubic,animations:{
            UIView.addKeyframe(withRelativeStartTime:0,relativeDuration:0.34) {
                self.stage.center=packet.center.offset(0,-h*0.24)
            }
            UIView.addKeyframe(withRelativeStartTime:0.28,relativeDuration:0.65) {
                self.stage.center=end.offset(0,-3)
                self.stage.transform = .identity
            }
            UIView.addKeyframe(withRelativeStartTime:0.93,relativeDuration:0.07) {
                self.stage.center=end
            }
        }){_ in
            guard self.epoch==token else{return}
            self.foley.play(.reveal)
            (self.board as? ReleasePaper)?.linerPrint?.play()
            self.lock=false
            self.stage.isUserInteractionEnabled=true
            UIView.animate(withDuration:0.18){
                self.toolsBar.alpha=1
                self.tally?.alpha=1
            }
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
        let layout=PlayLayout(screen:size,safe:area,wide:landscape,mirror:book.mirror,
                              honey:book.sheet == .honey)
        let usable=layout.viewport
        let w=layout.paper.width,h=layout.paper.height,bar=layout.header
        barHeight=bar
        pageFrame=usable
        stage=UIView(frame:layout.stage)
        stage.bounds=layout.stage
        stage.clipsToBounds=true
        stage.backgroundColor = .clear
        stage.isOpaque=false
        view.addSubview(stage)
        zoom=UIScrollView(frame:view.bounds)
        zoom.backgroundColor = .clear
        zoom.isOpaque=false
        zoom.delaysContentTouches=false
        zoom.maximumZoomScale=SheetCamera.playMaxScale;zoom.minimumZoomScale=0.4
        zoom.showsVerticalScrollIndicator=false;zoom.showsHorizontalScrollIndicator=false
        lockPlayCamera()
        zoom.contentInsetAdjustmentBehavior = .never
        let mx=usable.width*0.30,my=usable.height*0.29
        zoom.contentInset=UIEdgeInsets(top:usable.minY+my+bar*3,left:usable.minX+mx,
                                       bottom:size.maxY-usable.maxY+my,right:size.maxX-usable.maxX+mx)
        let index = PrintFit.layout(page:book.page,wide:landscape)
        let paper = ReleasePaper(frame: CGRect(x:0,y:0,width:w,height:h))
        paper.design=PackDesign(book.page)
        paper.layout=index
        if let theme=DeckScene(page:book.page) {paper.linerPrint=LinerPrint(theme,paper:paper)}
        if book.sheet == .tour {TourMotion.printStars(paper)}
        let field = layout.field
        board = paper
        board.isOpaque=true;board.contentScaleFactor=UIScreen.main.scale
        board.shade(5,0.49)
        board.layer.shadowPath=WrapperTop.cardShadowPath(board:paper.bounds,bar:bar)
        board.layer.masksToBounds=false
        zoom.addSubview(board);zoom.contentSize=board.bounds.size;stage.addSubview(zoom)
        let header=WrapperTop(CGRect(x:0,y:-bar,width:w,height:bar),page:book.page)
        board.addSubview(header)
        let toolsFrame=CGRect(x:usable.minX,y:area.minY,width:usable.width,height:48)
        toolsBar=UIView(frame:toolsFrame);view.addSubview(toolsBar)
        if let theme=DeckScene(page:book.page) {
            route=DeckRoute(theme,bar:toolsBar,stage:layout.stage)
        }
        counter()
        let back=button(toolsBar,"arrow.left","My sticker album",30,24){$0.goHome()}
        let bulb=button(toolsBar,"lightbulb.fill","Show a match",toolsFrame.width-30,24){$0.hint()}
        back.shade(2.7,0.40)
        bulb.layer.shadowColor=UIColor(hex:0x53f5ad).cgColor
        bulb.layer.shadowOffset = .zero
        bulb.layer.shadowRadius=9
        DeckScene(page:book.page)?.dress(back)
        hintButton=bulb
        bulb.layer.cornerRadius=bulb.bounds.width/2
        refreshHint()
        zoom.delegate=self
        let cuts=CutLines(frame:paper.bounds)
        board.addSubview(cuts);cutLines=cuts
        let earned=book.placed
        let places=DieBook.shared.sheets[book.sheet.rawValue + (landscape ? Sheet.allCases.count:0)]
        for cut in places {
            let well=Well(cut,field:field,sheet:index,ink:ink)
            slots[cut.id]=well;board.addSubview(well)
        }
        // Use the deal's actual locked zoom, including on a restored sheet
        // that can be unpeeled from the completion overview.
        let projection=handPose(book.printedDeal.first ?? []).scale * UIScreen.main.scale
        for well in slots.values {well.preparePrint(pixelsPerPoint:projection)}
        for cut in places where earned.contains(cut.id) {stick(cut.id)}
        Ambience.current=nil
        let tap=UITapGestureRecognizer(target:self,action:#selector(tapBoard(_:)))
        board.addGestureRecognizer(tap)
        let dbl=UITapGestureRecognizer(target:self,action:#selector(doubleTap(_:)))
        dbl.numberOfTapsRequired=2;board.addGestureRecognizer(dbl)
        let hold=UILongPressGestureRecognizer(target:self,action:#selector(unpeel(_:)))
        hold.minimumPressDuration=0.45;board.addGestureRecognizer(hold)
        tap.delegate=self;dbl.delegate=self;hold.delegate=self
        let trayRect=layout.tray
        rail=UIView(frame:trayRect)
        let shade=CALayer()
        shade.frame=layout.plank.offsetBy(dx:-trayRect.minX,dy:-trayRect.minY)
        if let theme=DeckScene(page:book.page) {
            theme.lineTray(shade,wide:landscape,mirror:book.mirror)
        } else {
            shade.backgroundColor=UIColor(hex:0x271418).withAlphaComponent(0.49).cgColor
        }
        rail.layer.addSublayer(shade)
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
        if !book.complete {
            frameGroup(animated:false)
            if book.opened && deal {paper.linerPrint?.play()}
        }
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
        _ = g
    }
    func lockPlayCamera(){
        zoom.isScrollEnabled=false
        zoom.pinchGestureRecognizer?.isEnabled=false
        zoom.bounces=false
        zoom.bouncesZoom=false
        zoom.alwaysBounceVertical=false
        zoom.alwaysBounceHorizontal=false
    }
    func counter(){
        countLabel.text="\(book.placed.count)/\(book.sheet.places.count)"
        route?.update(book.placed.count,total:book.sheet.places.count)
    }
    func scrollViewDidScroll(_ scrollView:UIScrollView) {
        guard !applyingPose,!reduced else{return}
        if !stuck.isEmpty {surface?.updateLighting(leaning,scrollView.zoomScale)}
        for tile in parked.values { tile.cap?.updateLighting(leaning,scrollView.zoomScale) }
        for piece in stuck.values {lightPiece(piece)}
    }
    func scrollViewDidZoom(_ scrollView:UIScrollView){
        guard !applyingPose else{return}
        applyTrayShift()
    }
    func stopCamera(){
        if cameraMove?.curve == .hand {
            stage.clipsToBounds=true
            for tile in loose.values {tile.transform = .identity}
            rail.alpha=1
            lock=false
        }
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
            applyTrayShift()
            scrollViewDidScroll(zoom)
            CATransaction.commit()
        }
        if abs(zoom.zoomScale-pose.scale)>0.0001 { zoom.setZoomScale(pose.scale, animated: false) }
        zoom.contentOffset = pose.offset
    }
    private func pan(_ scale:CGFloat,_ point:CGPoint,animated:Bool,duration:Double?=nil,curve:SheetCamera.Move.Curve = .easeOut){
        stopCamera()
        let target = SheetCamera.Pose(scale: scale, offset: point)
        let current = cameraPose
        guard animated, !reduced, UIView.areAnimationsEnabled, view.window != nil,
              abs(scale-current.scale) > 0.001 || point.distance(current.offset) > 1 else {
            applyCamera(target)
            return
        }
        cameraMove = SheetCamera.Move(from: current, to: target, field: pageFrame, duration:duration, curve:curve)
        if curve == .hand {
            // Keep the sheet continuous behind the fading rail. No pickup
            // can interrupt a glide or catch a tile before it is in place.
            lock=true
            glideClock=SheetCamera.GlideClock()
            stage.clipsToBounds=false
            revealTray(at:0)
        }
        depart = CACurrentMediaTime()
        let link = CADisplayLink(target:self,selector:#selector(track(_:)))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        travel = link
        link.add(to:.main,forMode:.common)
    }
    @discardableResult private func revealTray(at time:CGFloat) -> Bool {
        let reveal=SheetCamera.TrayReveal(time:time)
        rail.alpha=reveal.opacity
        let depth=landscape ? (book.mirror ? rail.frame.midX:view.bounds.maxX-rail.frame.midX)
                            : view.bounds.maxY-rail.frame.midY
        for (index,id) in trayOrder.enumerated() {
            guard let tile=loose[id] else{continue}
            let extent=landscape ? tile.bounds.width:tile.bounds.height
            let distance=((depth+16)/zoom.zoomScale+extent/2)*reveal.remaining(index)
            tile.transform=landscape ? CGAffineTransform(translationX:book.mirror ? -distance:distance,y:0)
                                     : CGAffineTransform(translationX:0,y:distance)
        }
        return reveal.remaining(max(0,trayOrder.count-1)) == 0
    }
    @objc private func track(_ link:CADisplayLink){
        guard let move = cameraMove, grabbed == nil else { stopCamera(); return }
        if move.curve == .hand {
            let time = reduced ? CGFloat.infinity : glideClock.advance(to:link.targetTimestamp)
            applyCamera(move.sample(time/CGFloat(move.duration)))
            if revealTray(at:time) {
                stopCamera()
                (board as? ReleasePaper)?.linerPrint?.play()
            }
        } else {
            let progress = CGFloat((link.targetTimestamp-depart) / move.duration)
            applyCamera(move.sample(progress))
            if progress >= 1 { stopCamera() }
        }
    }
    func refreshHint(active:Bool=false) {
        guard let b=hintButton else{return}
        b.isEnabled = !book.complete
        b.layer.shadowOpacity = b.isEnabled ? (active ? 1:0.75):0
        if let theme=DeckScene(page:book.page) {
            theme.dress(b)
            b.layer.shadowColor=theme.edge.cgColor
            if !active {return}
        }
        b.backgroundColor=UIColor(hex:active ? 0x93ffd0:0xfffdf7)
        b.layer.borderColor=UIColor(hex:b.isEnabled ? 0xb6ffda:0xffffff).cgColor
    }
    @objc func trayPan(_ g:UIPanGestureRecognizer){
        guard grabbed==nil,!lock else{return}
        let t=g.translation(in:rail)
        g.setTranslation(.zero,in:rail)
        trayShift += landscape ? t.y:t.x
        applyTrayShift()
    }
    // The strip and the paper share a single scale, including every
    // intermediate sample of a camera move.
    func applyTrayShift(){
        guard trayContent.superview === rail else{return}
        let scale=zoom.zoomScale
        let span=landscape ? rail.bounds.height:rail.bounds.width
        let length=trayExtent*scale
        trayShift=trayShift.clamped(min(0,span-length),0)
        let along=max(span,length)/2+trayShift
        trayContent.transform=CGAffineTransform(scaleX:scale,y:scale)
        trayContent.center=landscape ? CGPoint(x:rail.bounds.midX,y:along)
                                      : CGPoint(x:along,y:rail.bounds.midY)
    }
    func overview(_ animated:Bool){
        let fit=SheetCamera(field:pageFrame,sheet:board.bounds.size,header:barHeight,screenWidth:view.bounds.width)
            .overview(completed:book.complete)
        zoom.minimumZoomScale=min(zoom.minimumZoomScale,fit.scale)
        pan(fit.scale,fit.offset,animated:animated,duration:0.64)
    }
    private func handPose(_ ids:[Int])->SheetCamera.Pose {
        let hand=groupRect(ids)
        let camera=SheetCamera(field:pageFrame,sheet:board.bounds.size,header:barHeight,screenWidth:view.bounds.width)
        let widths=slots.values.map{$0.bounds.width}.sorted()
        return camera.frame(hand:hand,deal:book.printedDeal.map { groupRect($0) },
                            typicalWidth:widths[widths.count/2])
    }
    func frameGroup(animated:Bool=true){
        guard !book.complete,grabbed==nil,!groupRect(book.currentHand).isNull else{return}
        let target=handPose(book.currentHand)
        zoom.minimumZoomScale=min(zoom.minimumZoomScale,target.scale)
        pan(target.scale,target.offset,animated:animated,curve:.hand)
    }
    func viewForZooming(in scrollView:UIScrollView)->UIView? {board}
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
                    guard self.ceremony==nil,self.rail.isHidden else{return}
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
        func beginDemo(_ tries:Int=0){
            if (self.travel != nil||self.lock) && tries<48 {later(0.25){beginDemo(tries+1)};return}
            drag(32,middle){
                guard self.parked[32] != nil,self.stuck.isEmpty else{return}
                let a=self.target(32),b=self.target(33)
                drag(33,middle.offset(a.midX-b.midX,a.midY-b.midY)){
                    guard self.parked.count==2,self.loose[33]==nil else{return}
                    joinPair()
                }
            }
        }
        later(1.12){beginDemo()}
    }
}
#endif

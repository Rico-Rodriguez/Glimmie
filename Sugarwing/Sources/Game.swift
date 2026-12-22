import UIKit
import CoreMotion

@main final class AppDelegate:UIResponder,UIApplicationDelegate {
    var window:UIWindow?
    func application(_ application:UIApplication,didFinishLaunchingWithOptions options:[UIApplication.LaunchOptionsKey:Any]?=nil)->Bool {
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
    var near=false
    var dragStarted=false
    var lock=false
    var lastHint:Int?
    var coverPieces=[Vinyl]()
    var countLabel=UILabel()
    var isAlbum=false
    var slotsInRail=3
    var pageFrame:CGRect = .zero
    var epoch=0
    var ink:UIColor {book.sheet.color}
    var reduced:Bool {UIAccessibility.isReduceMotionEnabled}
    override var prefersStatusBarHidden:Bool {true}
    override var prefersHomeIndicatorAutoHidden:Bool {true}
    override func viewDidLoad(){
        super.viewDidLoad()
        view.backgroundColor=UIColor(hex:0xeeae78)
        #if DEBUG
        if let inspect=UserDefaults.standard.string(forKey:"inspect"){
            book=Scrapbook();book.opened=inspect != "cover"
            book.enter(inspect=="playing" ? 1:inspect=="master" ? 3:0)
            isAlbum=inspect=="album"
            let n=inspect=="completed" ? 8:inspect=="master" ? 22:inspect=="cover" ? 0:5
            book.filled[book.page]=Set(book.sheet.places.prefix(n).map(\.id))
            if book.complete {book.ribbons.insert(book.page)}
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
            for piece in self.coverPieces+Array(self.stuck.values)+Array(self.loose.values) {
                piece.glint(dx*0.78+CGFloat(piece.id%4)*0.065-0.1)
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
        view.subviews.forEach{$0.removeFromSuperview()}
        choice=nil;lastHint=nil;grabbed=nil;near=false;dragStarted=false;lock=false
        slots=[:];stuck=[:];loose=[:];coverPieces=[]
        let wood=UIImageView(image:Art.desk)
        wood.contentMode = .scaleAspectFill;wood.frame=view.bounds
        view.addSubview(wood)
        if isAlbum {album();return}
        if !book.opened {cover();return}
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
        let h=min(area.height*0.94,area.width*1.32)
        let w=h*2/3
        let outside=(area.width-w)/2
        let side=min(max(outside*0.78,area.width*0.28),h*0.43)
        for (i,id) in [0,5,14,2].enumerated(){
            let v=Vinyl(id,CGRect(x:0,y:0,width:side,height:side))
            let l=i%2==0
            v.center=CGPoint(x:area.midX+(l ? -1:1)*(w/2+outside*0.39),y:area.midY+(i<2 ? -1:1)*h*0.248)
            if outside<side*0.6 {
                v.center=CGPoint(x:area.midX+(l ? -1:1)*area.width*0.29,y:area.midY+(i<2 ? -1:1)*min(area.height*0.39,h*0.55))
            }
            v.transform=CGAffineTransform(rotationAngle:[-0.23,0.22,0.15,-0.12][i])
            v.shade(7);view.addSubview(v);coverPieces.append(v)
        }
        let packet=Packet(CGRect(x:area.midX-w/2,y:area.midY-h/2,width:w,height:h))
        packet.shade(10,0.44)
        packet.ripped={[weak self] _ in self?.foley.play(.foil,weight:0.36)}
        packet.opened={[weak self,weak packet] in
            guard let self=self,packet?.superview != nil else{return}
            self.book.opened=true;self.book.save();self.foley.play(.turn)
            self.rebuild(deal:true)
        }
        view.addSubview(packet)
        soundButton(area.maxX-23,area.minY+24)
        if !book.ribbons.isEmpty || book.filled.values.contains(where:{!$0.isEmpty}){
            button(view,"book.fill","Album",area.minX+23,area.minY+24){g in g.isAlbum=true;g.rebuild()}
        }
    }
    func table(_ deal:Bool){
        let bar:CGFloat=50
        let span=landscape ? area.height:area.width
        let depth=min((span-58)/3, min(164,(landscape ? area.width:area.height)*0.215))
        var usable=area
        let trayRect:CGRect
        if landscape {
            trayRect=CGRect(x:book.mirror ? area.minX:area.maxX-depth,y:area.minY,width:depth,height:area.height)
            usable.size.width-=depth+8
            if book.mirror {usable.origin.x+=depth+8}
        }else{
            trayRect=CGRect(x:area.minX,y:area.maxY-depth,width:area.width,height:depth)
            usable.size.height-=depth+8
        }
        let y=usable.minY+23
        button(view,"book.closed.fill","My sticker album",usable.minX+22,y){g in g.foley.play(.turn);g.isAlbum=true;g.rebuild()}
        button(view,"lightbulb.fill","Show a match",usable.maxX-22,y){$0.hint()}
        button(view,"plus.magnifyingglass","Zoom",usable.maxX-72,y){g in
            if g.zoom.zoomScale>1.01 {g.zoom.setZoomScale(1,animated:true)}
            else {g.magnify(CGPoint(x:g.board.bounds.midX,y:g.board.bounds.midY))}
        }
        let title=CGRect(x:usable.minX+51,y:y-18,width:usable.width-151,height:36)
        let strip=UIView(frame:title)
        strip.backgroundColor=UIColor(hex:0xfff6dc);strip.layer.cornerRadius=18;strip.shade(2)
        countLabel=label("",min(26,title.width/8),ink,strip.bounds.insetBy(dx:8,dy:1))
        countLabel.minimumScaleFactor=0.35
        strip.addSubview(countLabel);view.addSubview(strip)
        counter()
        usable.origin.y+=bar;usable.size.height-=bar
        pageFrame=usable
        zoom=UIScrollView(frame:usable)
        zoom.maximumZoomScale=3;zoom.minimumZoomScale=1
        zoom.showsVerticalScrollIndicator=false;zoom.showsHorizontalScrollIndicator=false
        zoom.contentInsetAdjustmentBehavior = .never;zoom.delegate=self
        zoom.layer.cornerRadius=17
        board=Paper(zoom.bounds,ink:ink)
        zoom.addSubview(board);zoom.contentSize=board.bounds.size;view.addSubview(zoom)
        let inner=board.bounds.insetBy(dx:12,dy:13)
        let ratio=inner.width/inner.height
        // Keep the printed sheet proportional on tall phones and wide tablets.
        let aspect:CGFloat=ratio>1 ? 1.385:1/1.385
        let w=min(inner.width,inner.height*aspect*1.24)
        let h=min(inner.height,inner.width/aspect*1.24)
        let printArea=CGRect(x:inner.midX-w/2,y:inner.midY-h/2,width:w,height:h)
        for place in book.layout {
            let well=Well(place,place.frame(in:printArea),ink:ink)
            slots[place.id]=well;board.addSubview(well)
            if book.placed.contains(place.id){stick(place.id)}
        }
        let tap=UITapGestureRecognizer(target:self,action:#selector(tapBoard(_:)))
        board.addGestureRecognizer(tap)
        let hold=UILongPressGestureRecognizer(target:self,action:#selector(unpeel(_:)))
        hold.minimumPressDuration=0.45;board.addGestureRecognizer(hold)
        rail=Paper(trayRect,ink:ink,carrier:true);view.addSubview(rail)
        slotsInRail=span>530 ? 4:3
        refill(deal)
        if book.complete {finish(false)}
    }
    func counter(){countLabel.text="\(book.sheet.name)  ·  \(book.placed.count)/\(book.sheet.places.count)"}
    func viewForZooming(in scrollView:UIScrollView)->UIView? {board}
    func magnify(_ p:CGPoint){
        let r=CGRect(x:p.x-pageFrame.width/4,y:p.y-pageFrame.height/4,width:pageFrame.width/2,height:pageFrame.height/2)
        zoom.zoom(to:r,animated:!reduced)
    }
}

import UIKit

extension Game {
    func finish(_ celebrate:Bool){
        let score=book.score ?? SheetScore(stickers:book.placed.count,usedHint:true,unlocked:nil)
        let earned=book.foilPrize
        let unlock=book.pendingPacks?.first{Scrapbook.required($0)>starsAtStart}
        let improved=score.total>(score.priorBest ?? 0)
        let play=celebrate && newlyScored && (improved || earned != nil || unlock != nil)
            && !reduced && UIView.areAnimationsEnabled && view.window != nil
        beeGuide?.rest()
        overview(play)
        rail.subviews.forEach{$0.removeFromSuperview()}
        let span=landscape ? rail.bounds.height:rail.bounds.width
        let depth=landscape ? rail.bounds.width:rail.bounds.height
        func at(_ t:CGFloat)->CGPoint {landscape ? CGPoint(x:depth/2,y:span*t):CGPoint(x:span*t,y:depth/2)}
        let a=at(0.19),show=at(0.5),b=at(0.81)
        button(rail,"magnifyingglass","Explore finished stickers",show.x,show.y,54){g in
            g.previewSticker(g.book.coverArt)
        }
        button(rail,"arrow.counterclockwise","Shuffle and replay",a.x,a.y,52){g in g.restartSheet()}
        let next=book.nextPage
        func caption(_ text:String,_ center:CGPoint) {
            let width:CGFloat=landscape ? min(100,depth):span*0.30
            let title=label(text,12,.white,CGRect(x:center.x-width/2,y:center.y+29,width:width,height:18))
            title.adjustsFontSizeToFitWidth=true;title.shade(1,0.85);rail.addSubview(title)
        }
        if (landscape ? span/3:depth)>=92 {
            caption("Replay",a);caption("Stickers",show);caption(next==nil ? "Album":"Next",b)
        }
        button(rail,next==nil ? "book.fill":"arrow.right","Continue",b.x,b.y,56){g in
            guard let id=next,g.book.pendingPacks?.contains(id) != true else{g.goHome();return}
            g.presentPage(id)
        }
        let best=book.bestScores?[book.page] ?? score.total
        let summary="★  \(book.stars)/10    ·    Best \(best.formatted())"
        let width=min(430,landscape ? toolsBar.bounds.width-114:area.width-18)
        let frame=landscape
            ? CGRect(x:toolsBar.frame.midX-width/2,y:toolsBar.frame.minY+1,width:width,height:46)
            : CGRect(x:area.midX-width/2,y:pageFrame.minY+3,width:width,height:74)
        let card=Tally(score:score,sheet:book.sheet,art:book.coverArt,summary:summary,
                       progress:CGFloat(book.stars)/CGFloat(Sheet.allCases.count),frame:frame)
        card.accessibilityHint="See your stickers"
        card.open={ [weak self] in
            guard let self else{return}
            self.browsingCollection=true
            self.previewSticker(self.book.coverArt)
        }
        for control in toolsBar.subviews where control is UIButton && control.center.x>45 {control.isHidden=true}
        tally?.removeFromSuperview()
        view.addSubview(card);tally=card
        guard play else{return}
        let scene=Celebration(game:self,card:card,unlock:unlock,foil:earned)
        ceremony=scene
        scene.begin()
    }
}

// A single timeline owns the whole presentation. Scores and rewards have
// already been committed, so interruption and skipping cannot award twice.
final class Celebration:UIControl {
    private weak var game:Game?
    private let card:Tally
    private let bee=UIImageView(image:Art.stickers[68])
    private let sweep=CAGradientLayer()
    private var goldSweep:CAGradientLayer?
    private var goldShown=false
    private var beeHome:CGPoint = .zero
    private var beeSide:CGFloat=0
    private var honey=false
    private var prize:UIView?
    private var link:CADisplayLink?
    private var start:CFTimeInterval=0
    private var lastTick=0
    private var shimmer=false,popped=false,settled=false,dropped=false

    init(game:Game,card:Tally,unlock:Int?,foil:Int?){
        self.game=game;self.card=card
        super.init(frame:game.view.bounds)
        accessibilityLabel="Skip celebration";isAccessibilityElement=true
        accessibilityViewIsModal=true
        addTarget(self,action:#selector(skip),for:.touchUpInside)
        let area=game.pageFrame
        let side=min(area.width*0.56,area.height*0.49,310)
        bee.frame=CGRect(x:area.maxX-side-10,y:area.maxY-side-8,width:side,height:side)
        bee.shade(9,0.42);bee.isHidden=true;addSubview(bee)
        beeHome=bee.center;beeSide=side
        if let ambience=Ambience.forPage(game.book.page) {
            // The themed sheet opens its ceremony with its own sheen,
            // in the half-second before the white sweep's beat.
            honey=true
            let gold=CAGradientLayer()
            gold.frame=game.board.bounds
            gold.colors=[UIColor.clear.cgColor,ambience.sheenGold.withAlphaComponent(0.32).cgColor,UIColor.clear.cgColor]
            gold.startPoint=CGPoint(x:0,y:0.6);gold.endPoint=CGPoint(x:1,y:0.4)
            gold.actions=["locations":NSNull(),"opacity":NSNull()]
            goldSweep=gold
        }
        if unlock != nil || foil != nil {
            let gift:UIView
            if let unlock {gift=StudioPrint.cover(unlock)}
            else {
                let v=Vinyl(foil!,CGRect(x:0,y:0,width:88,height:88))
                v.gild();gift=v
            }
            let h=min(130,game.landscape ? game.rail.bounds.width*0.88:game.rail.bounds.height*0.95)
            gift.bounds=CGRect(x:0,y:0,width:unlock==nil ? h:h*2/3,height:h)
            gift.center=CGPoint(x:game.rail.frame.midX,y:game.rail.frame.midY)
            gift.shade(6,0.6);gift.isHidden=true
            addSubview(gift);prize=gift
        }
        sweep.frame=game.board.bounds
        sweep.colors=[UIColor.clear.cgColor,UIColor.white.withAlphaComponent(0.34).cgColor,UIColor.clear.cgColor]
        sweep.startPoint=CGPoint(x:0,y:0.6);sweep.endPoint=CGPoint(x:1,y:0.4)
        sweep.actions=["locations":NSNull(),"opacity":NSNull()]
    }
    required init?(coder:NSCoder){fatalError()}
    func begin(){
        guard let game else{return}
        game.view.addSubview(self)
        game.rail.alpha=0;card.alpha=0;card.update(count:0,bar:0)
        game.foley.play(.celebrate,weight:0.67)
        start=CACurrentMediaTime()
        let timer=CADisplayLink(target:self,selector:#selector(step(_:)))
        timer.add(to:.main,forMode:.common);link=timer
    }
    @objc private func step(_ timer:CADisplayLink){
        guard let game,window != nil else{cancel();return}
        let time=timer.targetTimestamp-start
        func fraction(_ at:Double,_ duration:Double)->CGFloat {CGFloat((time-at)/duration).clamped(0,1)}
        // The gold sheen owns the window before 0.6 on a themed sheet.
        // Nothing else ever ran there; no existing beat moves.
        if let gold=goldSweep {
            if time>=0.6 {
                if gold.superlayer != nil {gold.removeFromSuperlayer()}
            } else if time>=0.02 {
                if !goldShown {goldShown=true;game.board.layer.addSublayer(gold)}
                let g=Double(fraction(0.02,0.53))*1.6-0.3
                gold.locations=[NSNumber(value:g-0.26),NSNumber(value:g),NSNumber(value:g+0.26)]
            }
        }
        guard time>=0.6 else{return}
        if !shimmer {
            shimmer=true;game.board.layer.addSublayer(sweep)
            for v in game.stuck.values.shuffled().prefix(3) {v.confirmFit()}
        }
        let t=Double(fraction(0.6,0.4))*1.6-0.3
        sweep.locations=[NSNumber(value:t-0.26),NSNumber(value:t),NSNumber(value:t+0.26)]
        guard time>=1.0 else{return}
        if !popped {
            popped=true;sweep.removeFromSuperlayer()
            game.foley.play(.bloom,weight:0.5);bee.isHidden=false
        }
        let pop=fraction(1,0.45)
        let rise:CGFloat=1.15*sin(pop/0.65 * CGFloat.pi/2)
        let overshoot:CGFloat=(1-pop)/0.35
        let bounce:CGFloat=pop<0.65 ? rise:1+0.15*overshoot*overshoot
        let scale=bounce*(1-fraction(2.35,0.18))
        bee.transform=CGAffineTransform(rotationAngle:(1-pop)*0.24).scaledBy(x:scale,y:scale)
        if honey {
            // One happy loop in the quiet between the pop settling
            // (1.45) and the shrink at 2.35. Home again before both.
            let loop=fraction(1.5,0.8)
            if loop>0 && loop<1 {
                let a=Double(loop)*2*Double.pi
                bee.center=beeHome.offset(CGFloat(sin(a))*beeSide*0.30,CGFloat(1-cos(a))*beeSide*0.22)
            } else {bee.center=beeHome}
        }
        guard time>=2.53 else{return}
        bee.isHidden=true
        let slide=fraction(2.53,0.32)
        card.alpha=slide;card.transform=CGAffineTransform(translationX:0,y:-98*pow(1-slide,3))
        guard time>=2.85 else{return}
        let count=fraction(2.85,1.0),bar=fraction(3.85,0.70)
        let tick=Int(11*pow(count,1.26))
        if tick>lastTick {game.foley.play(.tick);lastTick=tick}
        card.update(count:count*count*(3-2*count),bar:bar*bar*(3-2*bar))
        if count==1 && !settled {settled=true;game.foley.success()}
        guard bar==1 else{return}
        if let prize {
            if !dropped {
                dropped=true;prize.isHidden=false;game.foley.play(.swish)
                (prize as? Vinyl)?.foilSweep()
            }
            let fall=fraction(4.55,0.42)
            prize.alpha=min(fall*4,1)*(1-fraction(5.71,0.24))
            let dy=(fall*fall-1)*min(245,game.area.height*0.41)
            prize.transform=CGAffineTransform(translationX:0,y:dy).rotated(by:-0.42+fall*0.5)
            if fall==1 && prize.tag==0 {
                prize.tag=1;game.foley.play(.reveal)
                Sparkle.scatter(on:prize.layer,around:prize.bounds)
            }
        }
        let controls=fraction(prize==nil ? 4.65:5.95,0.35)
        game.rail.alpha=controls
        if controls==1 {cancel()}
    }
    @objc private func skip(){
        game?.overview(false)
        cancel()
    }
    func cancel(){
        link?.invalidate();link=nil
        card.settle();card.alpha=1;card.transform = .identity
        sweep.removeFromSuperlayer();goldSweep?.removeFromSuperlayer();removeFromSuperview()
        game?.foley.stopSting()
        game?.rail.alpha=1;game?.ceremony=nil
    }
}

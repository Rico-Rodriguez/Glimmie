import UIKit
import AVFoundation

final class Foley {
    enum Cue:String, CaseIterable {case foil, peel, press, lift, tick, putBack, turn, celebrate, grip, tack, release, click, paper, hint, swish, reveal, bloom, tear, wrong, park, deal, count}
    static func variants(_ cue:Cue)->Int { (cue == .tear || cue == .celebrate) ? 1:3 }
    private var players=[Cue:[AVAudioPlayer]]()
    private var variation=0
    private var music:AVAudioPlayer?
    private var retiring:AVAudioPlayer?
    private var track = "Daytrip"
    private var dragTravel:CGFloat=0
    private var lastBrush:CFTimeInterval=0
    func drag(_ distance:CGFloat){
        dragTravel+=distance
        let now=CACurrentMediaTime()
        guard dragTravel>=54,now-lastBrush>=0.14 else{return}
        dragTravel=0;lastBrush=now
        play(.tack,speed:0.92+min(0.25,distance/90))
    }
    func scene(_ page:Int?){
        let next:String
        switch page {
        case nil: next="Daytrip"
        case Scrapbook.shellPage: next="PearlGroove"
        case Sheet.tour.rawValue: next="NightService"
        case Sheet.honey.rawValue: next="CloverWaltz"
        case Sheet.treats.rawValue: next="PorcelainLeaves"
        case Sheet.invitations.rawValue: next="LettersAtDusk"
        case Sheet.pearl.rawValue: next="TidalFanfare"
        case Sheet.berry.rawValue: next="OrchardLocal"
        case Sheet.star.rawValue: next="FireflyLake"
        case Sheet.party.rawValue: next="SidewalkStrut"
        case Sheet.ballroom.rawValue: next="RoseglassWaltz"
        case Sheet.fair.rawValue: next="MidwaySwing"
        default: next="PaperTrail"
        }
        guard next != track else{return}
        retiring?.stop()
        retiring=music
        retiring?.setVolume(0,fadeDuration:0.22)
        if let old=retiring {
            DispatchQueue.main.asyncAfter(deadline:.now()+0.24){[weak self,weak old] in
                old?.stop()
                if self?.retiring === old {self?.retiring=nil}
            }
        }
        track=next;music=nil
        if foreground {resume()}
    }
    private var foreground=false
    var quiet=false {didSet {if quiet {stop()} else if foreground {resume()}}}
    func resume(){
        foreground=true
        guard !quiet else{return}
        if music==nil,let file=Bundle.main.url(forResource:track,withExtension:"wav",subdirectory:"Media"){
            music=try? AVAudioPlayer(contentsOf:file)
            music?.numberOfLoops = -1;music?.volume=0
        }
        if music?.isPlaying==false {music?.play();music?.setVolume(1,fadeDuration:0.32)}
    }
    func suspend(){foreground=false;stop()}
    func endTear(){players[.tear]?.forEach{$0.setVolume(0,fadeDuration:0.06)}}
    func success(){UINotificationFeedbackGenerator().notificationOccurred(.success)}
    func stopSting(){players[.celebrate]?.forEach{$0.stop()}}

    private let impact=UIImpactFeedbackGenerator(style:.soft)
    init(){
        try? AVAudioSession.sharedInstance().setCategory(.ambient,mode:.default,options:.mixWithOthers)
        for cue in Cue.allCases {
            let count=Self.variants(cue)
            players[cue]=(0..<count).compactMap{v in
                let p=try? AVAudioPlayer(data:Self.sound(cue,v))
                // The tear retriggers every few millimetres. Give those
                // bursts their own pitched samples instead of restarting
                // a time-stretch processor in the display link.
                p?.enableRate = cue == .tack || cue == .release
                p?.prepareToPlay()
                return p
            }
        }
    }
    func prepareGrip(){impact.prepare()}
    func play(_ cue:Cue, weight:CGFloat=0, speed:CGFloat=1){
        if cue == .grip {dragTravel=0;lastBrush=CACurrentMediaTime()}
        if weight>0 {impact.impactOccurred(intensity:weight)}
        if cue == .grip || cue == .peel || cue == .tack || cue == .foil {impact.prepare()}
        guard !quiet, let list=players[cue],!list.isEmpty else {return}
        variation+=1
        let intensity = ((speed-0.82)/0.44).clamped(0,1)
        let sample = Int((intensity*CGFloat(list.count-1)).rounded())
        let index = cue == .foil ? sample : variation%list.count
        let p=list[index]
        // Reserve headroom for the continuous bed. Prioritize the new
        // transient, sharing the remaining peak budget with sounding tails.
        let level:Float
        switch cue {
        case .foil: level=Float(0.12+weight*0.32)
        case .grip,.tick: level=0.36
        case .tack: level=0.115
        case .count: level=0.18
        case .paper,.park,.wrong,.deal,.peel,.putBack,.turn,.swish: level=0.52
        case .celebrate: level=0.72
        case .tear: level=0.64
        default: level=0.75
        }
        let tails=players.values.joined().filter{$0 !== p && $0.isPlaying}
        let peak:Float=cue == .celebrate ? 0.708:0.501
        let room=max(0,0.75-level*peak)
        let budget=tails.reduce(Float.zero){$0+$1.volume*0.708}
        if budget>room {for other in tails {other.volume*=room/budget}}
        p.volume=level
        if p.enableRate {p.rate=Float(speed.clamped(0.68,1.32))}
        p.currentTime=0;p.play()
    }
    func stop(){retiring?.stop();music?.pause();players.values.joined().forEach{$0.stop()}}

    static func sound(_ cue:Cue,_ v:Int)->Data {
        guard let url=Bundle.main.url(forResource:cue.rawValue+String(v),withExtension:"wav",subdirectory:"Media"),
              let data=try? Data(contentsOf:url) else{return Data()}
        return data
    }
}

import UIKit
import AVFoundation

final class Foley {
    enum Cue:Int, CaseIterable {case foil, peel, press, lift, tick, putBack, turn, celebrate, grip, tack, release, click, paper, hint, swish, reveal, bloom, tear}
    private var players=[Cue:[AVAudioPlayer]]()
    private var variation=0
    private var music:AVAudioPlayer?
    private var foreground=false
    var quiet=false {didSet {if quiet {stop()} else if foreground {resume()}}}
    func resume(){
        foreground=true
        guard !quiet else{return}
        if music==nil,let file=Bundle.main.url(forResource:"Daytrip",withExtension:"wav",subdirectory:"Media"){
            music=try? AVAudioPlayer(contentsOf:file)
            music?.numberOfLoops = -1
        }
        if music?.isPlaying==false {music?.play()}
    }
    func suspend(){foreground=false;stop()}
    func endTear(){players[.tear]?.forEach{$0.setVolume(0,fadeDuration:0.06)}}
    func success(){UINotificationFeedbackGenerator().notificationOccurred(.success)}
    func stopSting(){players[.celebrate]?.forEach{$0.stop()}}

    private let impact=UIImpactFeedbackGenerator(style:.soft)
    init(){
        try? AVAudioSession.sharedInstance().setCategory(.ambient,mode:.default,options:.mixWithOthers)
        for cue in Cue.allCases {
            let count = (cue == .tear || cue == .celebrate) ? 1:3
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
        case .tack,.grip,.tick: level=0.40
        case .tear: level=0.64
        default: level=1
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
    func stop(){music?.pause();players.values.joined().forEach{$0.stop()}}
    // Short bursts of band-limited friction with irregular adhesive releases.
    static func sound(_ cue:Cue,_ v:Int)->Data {
        let rate=24000
        let length=[0.075,0.12,0.22,0.11,0.08,0.15,0.27,1.3,0.055,0.067,0.115,0.124,0.08,0.25,0.25,0.30,0.20,1.30][cue.rawValue]
        let count=Int(length*Double(rate))
        var data=Data()
        func put<T:FixedWidthInteger>(_ number:T){
            var word=number.littleEndian
            withUnsafeBytes(of:&word){data.append(contentsOf:$0)}
        }
        data.append(contentsOf:"RIFF".utf8);put(UInt32(36+count*2))
        data.append(contentsOf:"WAVEfmt ".utf8);put(UInt32(16));put(UInt16(1));put(UInt16(1));put(UInt32(rate));put(UInt32(rate*2));put(UInt16(2));put(UInt16(16))
        data.append(contentsOf:"data".utf8);put(UInt32(count*2))
        var state=UInt32(153+v)
        var low=0.0,burst=0.0,adhesion=0.0
        let pitch=cue == .foil ? 0.82+Double(v)*0.22 : Double(v)*0.044+0.95
        var samples=[Double]()
        samples.reserveCapacity(count)
        var filtered=0.0
        for i in 0..<count {
            let t=Double(i)/Double(rate),u=t/length
            state=1664525 &* state &+ 1013904223
            let noise=Double(state)/2147483648-1
            low+=0.38*(noise-low)
            burst=noise>0.977 ? 1:burst*0.963
            let phase=t*2*Double.pi*pitch
            var sample=0.0
            switch cue {
            case .foil,.peel,.turn:
                let coarse=cue == .foil ? noise-low:low
                sample=(0.18+burst*0.98)*sin(u * .pi)*coarse
                if cue == .turn {sample=low*0.46*sin(u * .pi)}
                if cue == .peel {
                    // A dense initial crackle breaks into individual tack
                    // sounds as the contact patch shrinks.
                    let strain=0.5+0.5*sin(phase*(28+35*u))
                    if noise>0.956+0.038*u {adhesion=0.6+strain*0.4}
                    adhesion*=0.985
                    let pop=sin(phase*(345+175*u))
                    let grain=(0.33+0.55*u)*(noise-low)+0.17*low+0.09*pop
                    sample=(0.08+adhesion)*grain*min(1,(1-u)*4)
                }
            case .grip:
                sample=(0.22*low+0.11*sin(phase*230))*exp(-5*u)
            case .tack:
                let texture=0.29*(noise-low)+0.42*low
                sample=texture*(0.15+burst)*exp(-3*u)
                sample+=0.105*sin(phase*(390+310*u))*exp(-8*u)
            case .release:
                let snap=sin(phase*(450-172*u))*0.32
                sample=(snap+0.49*low+0.17*noise)*exp(-7*u)
            case .click:
                let ping=sin(phase*890)*0.25+sin(phase*1335)*0.13
                sample=(0.38*low+ping)*exp(-49*t)
                if t>0.024 {sample+=sin(phase*1170)*0.23*exp(-61*(t-0.024))}
            case .paper,.press:
                filtered+=0.20*(low-filtered)
                if t<0.08 {
                    sample=(0.975*sin(phase*(232-470*t))*exp(-39*t)+filtered*1.4*exp(-60*t))*min(1,(0.08-t)*170)
                }
                if cue == .press && t>0.02 {
                    let d=t-0.02
                    let chime=0.67*sin(phase*1318.5)+0.33*sin(phase*1975.5)
                    sample+=0.245*chime*exp(-17*d)*min(1,d*400)
                }
            case .tick:
                sample=(sin(phase*724)+0.41*sin(phase*1720)+low*0.45)*exp(-76*t)
            case .lift:
                sample=sin(phase*(410+180*u))*exp(-6*u)*0.38
            case .putBack,.swish,.tear:
                let up=cue == .tear
                let band=up ? u:1-u
                filtered+=(0.08+0.75*band)*(noise-filtered)
                let edge=up ? 0.44+burst+0.11*sin(phase*65):1.0
                sample=(filtered-low*0.32)*edge*pow(sin(u * .pi),0.55)
            case .hint:
                sample=(sin(phase*1568)+0.26*sin(phase*3136))*exp(-13*t)
            case .reveal:
                for (k,hz) in [880.0,1318.51,1760].enumerated() {
                    let d=t-Double(k)*0.046
                    if d>=0 {sample+=sin(2 * .pi*hz*d)*exp(-18*d)*min(1,d*300)}
                }
            case .bloom:
                sample=sin(phase*(285+430*t))*exp(-19*t)+low*0.4*exp(-32*t)
            case .celebrate:
                for (k,hz) in [523.25,659.25,783.99,1046.5,1396.91].enumerated(){
                    let d=t-Double(k)*0.158
                    if d>=0 {
                        let p=d*2*Double.pi*hz
                        sample+=(sin(p)+0.25*sin(3.01*p)*exp(-11*d))*exp(-6*d)*min(1,d*110)*0.28
                    }
                }
            }
            let fade=min(1, min(t*1800,(length-t)*120))
            samples.append(sample*fade)
        }
        let peak=samples.reduce(0.0001){max($0,abs($1))}
        let gain:Double=(cue == .celebrate ? 0.708:0.501)*32767/peak
        for value in samples {put(Int16(value*gain))}
        return data
    }
}

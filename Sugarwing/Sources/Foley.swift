import UIKit
import AVFoundation

final class Foley {
    enum Cue:Int, CaseIterable {case foil, peel, press, lift, tick, putBack, turn, celebrate, grip, tack, release, click}
    private var players=[Cue:[AVAudioPlayer]]()
    private var variation=0
    var quiet=false
    private let impact=UIImpactFeedbackGenerator(style:.soft)
    init(){
        try? AVAudioSession.sharedInstance().setCategory(.ambient,mode:.default,options:.mixWithOthers)
        for cue in Cue.allCases {
            players[cue]=(0..<3).compactMap{v in
                let p=try? AVAudioPlayer(data:Self.sound(cue,v))
                p?.prepareToPlay()
                return p
            }
        }
    }
    func play(_ cue:Cue, weight:CGFloat=0){
        if weight>0 {impact.impactOccurred(intensity:weight)}
        guard !quiet, let list=players[cue],!list.isEmpty else {return}
        variation+=1
        let p=list[variation%list.count];p.currentTime=0;p.play()
    }
    func stop(){players.values.joined().forEach{$0.stop()}}
    // Short bursts of band-limited friction with irregular adhesive releases.
    static func sound(_ cue:Cue,_ v:Int)->Data {
        let rate=24000
        let length=[0.09,0.22,0.20,0.11,0.056,0.20,0.27,1.42,0.054,0.067,0.115,0.124][cue.rawValue]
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
        var low=0.0,burst=0.0
        let pitch=Double(v)*0.044+0.95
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
                if cue == .peel {sample+=sin(phase*(250+330*u))*burst*0.11}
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
            case .press:
                sample=sin(phase*(232-470*t))*0.69*exp(-35*t)+low*exp(-65*t)
                if t>0.035 {sample+=0.14*sin(phase*620)*exp(-86*(t-0.035))}
            case .tick,.lift,.putBack:
                let hz=cue == .tick ? 1120.0:(cue == .lift ? 410+180*u:440-152*u)
                sample=sin(phase*hz)*exp(-6*u)*0.38
            case .celebrate:
                for (k,hz) in [659.25,830.61,987.77,1318.5,1661.22,1975.5].enumerated(){
                    let d=t-Double(k)*0.105
                    if d>=0 {
                        let p=d*2*Double.pi*hz
                        sample+=(sin(p)+0.19*sin(2.006*p))*exp(-6*d)*min(1,d*110)*0.28
                    }
                }
            }
            let fade=min(1, min(t*1800,(length-t)*120))
            put(Int16(max(-1,min(1,sample))*fade*27000))
        }
        return data
    }
}

"""Run inside Sugarwing. Use a Linux Swift toolchain under WSL for the review camera."""
from pathlib import Path
import subprocess,sys
root=Path(__file__).resolve().parents[2]
out=root/'build'
out.mkdir(exist_ok=True)
def source(name):
    return (root/'Sources'/f'{name}.swift').read_text(encoding='utf8')
swift="import Foundation\n"+source('Book').split('struct Cut:')[0].split('import UIKit')[1]
swift+=source('SheetCamera').replace('import UIKit','')
swift+='private enum Rim'+source('Press').split('private enum Rim')[1].split('final class Well')[0]
swift+="""
struct Cell:Decodable {let die:[[CGFloat]]}
struct Deals:Decodable {let deals:[[[[Int]]]]}
struct Config:Encodable {
    let width,height,header,pad,unitX,unitY:CGFloat
    let dies:[Int:[CGFloat]]
    let poses:[[CGFloat]]
}
let data=try Data(contentsOf:URL(fileURLWithPath:"Media/paper-lines.json"))
let lines=try JSONDecoder().decode([[Int:Cell]].self,from:data)
let cuts=try Data(contentsOf:URL(fileURLWithPath:"Media/cuts.json"))
let hand=try JSONDecoder().decode(Deals.self,from:cuts).deals[7][0]
var output=[Int:Config]()
for i in [7,17] {
    let wide=i==17
    let screen=CGRect(x:0,y:0,width:wide ? 844:390,height:wide ? 390:844)
    let safe=wide ? CGRect(x:47,y:0,width:750,height:369):CGRect(x:0,y:47,width:390,height:763)
    let layout=PlayLayout(screen:screen,safe:safe,wide:wide,mirror:false,honey:false)
    let f=layout.field
    let sx=f.width/(wide ? 976:640),sy=f.height/640
    let camera=SheetCamera(field:layout.viewport,sheet:layout.paper,header:layout.header)
    let dies=lines[i].mapValues{Rim.contour($0.die[0],wide:wide,sheet:i)}
    var poses=[[CGFloat]]()
    for batch in [hand[0],hand[3],[]] {
        var region=CGRect.null
        for id in batch {
            let points=dies[id]!
            for k in stride(from:0,to:points.count,by:2) {
                region=region.union(CGRect(x:f.minX+sx*points[k],y:f.minY+sy*points[k+1],width:0,height:0))
            }
        }
        let pose=batch.isEmpty ? camera.overview(completed:true):camera.frame(region)
        poses.append([pose.scale,pose.offset.x,pose.offset.y])
    }
    output[i]=Config(width:layout.paper.width,height:layout.paper.height,header:layout.header,pad:f.minX,unitX:sx,unitY:sy,dies:dies,poses:poses)
}
try JSONEncoder().encode(output).write(to:URL(fileURLWithPath:"build/frames.json"))
"""
(out/'Frames.swift').write_text(swift,encoding='utf8')
subprocess.run(['wsl.exe','-e',sys.argv[1] if len(sys.argv)>1 else 'swift','build/Frames.swift'],check=True,cwd=root)


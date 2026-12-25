"""Run inside Sugarwing. Use a Linux Swift toolchain under WSL for the review camera."""
from pathlib import Path
import subprocess,sys,json,base64
import cv2,numpy as np
root=Path(__file__).resolve().parents[2]
out=root/'build'
out.mkdir(exist_ok=True)
def source(name):
    return (root/'Sources'/f'{name}.swift').read_text(encoding='utf8')
swift="import Foundation\n"+source('Book').split('struct Cut:')[0].split('import UIKit')[1]
swift+=source('SheetCamera').replace('import UIKit','')
swift+='private enum Rim'+source('Press').split('private enum Rim')[1].split('final class Well')[0]
swift+="""
struct Volume:Decodable {let deals:[[[[Int]]]]}
struct Cell:Decodable {let die:[[CGFloat]]}
struct Config:Encodable {
    let width,height,header,pad,unitX,unitY:CGFloat
    let dies:[Int:[CGFloat]]
    let poses:[Int:[CGFloat]]
    let tray,plank,viewport:[CGFloat]
}
let data=try Data(contentsOf:URL(fileURLWithPath:"Media/paper-lines.json"))
let lines=try JSONDecoder().decode([[Int:Cell]].self,from:data)
func deal(_ file:String,_ page:Int,_ index:Int) throws -> [[Int]] {
    let json=try Data(contentsOf:URL(fileURLWithPath:"Media/"+file+".json"))
    return try JSONDecoder().decode(Volume.self,from:json).deals[page][index]
}
var output=[Int:Config]()
for i in [7,8,17,18] {
    let wide=i>10, honey=i%10==8
    let screen=CGRect(x:0,y:0,width:wide ? 844:390,height:wide ? 390:844)
    let safe=wide ? CGRect(x:47,y:0,width:750,height:369):CGRect(x:0,y:47,width:390,height:763)
    let layout=PlayLayout(screen:screen,safe:safe.insetBy(dx:0,dy:5),wide:wide,mirror:false,honey:honey)
    let f=layout.field
    let sx=f.width/(wide ? 976:640),sy=f.height/640
    let camera=SheetCamera(field:layout.viewport,sheet:layout.paper,header:layout.header,screenWidth:screen.width)
    let dies=lines[i].mapValues{cell in
        precondition(cell.die.count==1)
        return honey ? cell.die[0] : Rim.contour(cell.die[0],wide:wide,sheet:i)
    }
    var poses=[Int:[CGFloat]]()
    let groups=try honey ? deal("bonus",0,0) : deal("cuts",7,7)
    let seats=dies.mapValues { points -> CGRect in
        var region=CGRect.null
        for k in stride(from:0,to:points.count,by:2) {
            region=region.union(CGRect(x:f.minX+sx*points[k],y:f.minY+sy*points[k+1],width:0,height:0))
        }
        return region
    }
    let widths=seats.values.map{$0.width}.sorted()
    let regions=groups.map { ids in ids.reduce(CGRect.null){$0.union(seats[$1]!)} }
    for (n,hand) in groups.enumerated() {
        let pose=camera.frame(hand:regions[n],deal:regions,typicalWidth:widths[widths.count/2])
        for id in hand {poses[id]=[pose.scale,pose.offset.x,pose.offset.y]}
    }
    let final=camera.overview(completed:true)
    poses[-1]=[final.scale,final.offset.x,final.offset.y]
    func box(_ r:CGRect)->[CGFloat] {[r.minX,r.minY,r.width,r.height]}
    output[i]=Config(width:layout.paper.width,height:layout.paper.height,header:layout.header,pad:f.minX,unitX:sx,unitY:sy,dies:dies,poses:poses,tray:box(layout.tray),plank:box(layout.plank),viewport:box(layout.viewport))
}
try JSONEncoder().encode(output).write(to:URL(fileURLWithPath:"build/phase2.json"))
"""
(out/'Phase2Frames.swift').write_text(swift,encoding='utf8')
subprocess.run(['wsl.exe','-e',sys.argv[1] if len(sys.argv)>1 else 'swift','build/Phase2Frames.swift'],check=True,cwd=root)



# Sample the actual Swift seed flood and inverse meshes in a raw RGBA buffer.
media=root/'Media'
def compile_sampler():
    m=(root/'Sources/Mould.swift').read_text()
    cut=(root/'Sources/Vinyl.swift').read_text()
    src="""import Foundation
struct Subject {let seed:Int}
func render(_ id:String, _ n:Int, _ cell:Subject) throws {
    let data=try Data(contentsOf:URL(fileURLWithPath:id+".uv"))
    let bytes=UnsafeMutablePointer<UInt8>.allocate(capacity:n*n*4)
    defer {bytes.deallocate()}
    try Data(contentsOf:URL(fileURLWithPath:id+".raw")).copyBytes(to:bytes,count:n*n*4)
"""+cut[cut.index('        var seen='):cut.index('        return UIImage(cgImage:ctx.makeImage()!')]+"""
    let side=49
"""+m[m.index('        precondition(data.count'):m.index('        let ctx=')].replace(' && image.height==n','')+"""
    let output=UnsafeMutablePointer<SIMD4<UInt8>>.allocate(capacity:n*n)
    defer {output.deallocate()}
    output.initialize(repeating:.zero,count:n*n)
    let input=UnsafeRawPointer(bytes).assumingMemoryBound(to:SIMD4<UInt8>.self)
    let pitch=n
"""+m[m.index('        let step='):m.index('        return UIImage')]+"""
    try Data(bytes:output,count:n*n*4).write(to:URL(fileURLWithPath:id+".face"))
}
while let line=readLine(){
    let p=line.split(separator:" ")
    try render(String(p[0]),Int(p[1])!,Subject(seed:Int(p[2])!))
}
"""
    (out/'sample.swift').write_text(src)
    subprocess.run(['wsl.exe','-e',(sys.argv[1] if len(sys.argv)>1 else 'swift')+'c','-O','build/sample.swift','-o','build/sampler'],check=True)
def faces(cells,folder):
    folder=Path(folder)
    folder.mkdir(exist_ok=True)
    atlas=cv2.imread(str(media/'meadow.png'),-1)
    subjects=json.loads((media/'subjects.json').read_text())
    jobs=[]
    for key,c in cells.items():
        s=subjects[c['art']]
        assert s['atlas']==4
        n=s['side']
        a=np.zeros((n,n,4),np.uint8)
        x,y=s['x'],s['y']
        crop=atlas[max(0,y):y+n,max(0,x):x+n]
        i,j=max(-y,0),max(-x,0)
        a[i:i+len(crop),j:j+crop.shape[1]]=crop
        a[:,:,:3]=np.rint(a[:,:,:3]*(a[:,:,3:]/255))
        path=folder/key
        a.tofile(path.with_suffix('.raw'))
        path.with_suffix('.uv').write_bytes(base64.b64decode(c['uv']))
        jobs.append(f"{path.as_posix()} {n} {s['seed']}\n")
    subprocess.run(['wsl.exe','-e','./build/sampler'],input=''.join(jobs).encode(),check=True)


compile_sampler()
pages=json.loads((media/'paper-lines.json').read_text())
for i in (8,18):
    faces(pages[i],f'build/phase{i}')

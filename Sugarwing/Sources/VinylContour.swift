import Foundation

// Work in sheet units before translating to the individual sticker frames.
// The graph depends only on the cut network, never on pack, print or tier.
enum VinylContour {
    private struct Vertex:Hashable {
        let x,y:CGFloat
        var point:CGPoint {CGPoint(x:x,y:y)}
    }

    static func sheet(_ cuts:[Int:[CGFloat]])->[Int:[CGFloat]] {
        var paths=[Int:[Vertex]](),neighbors=[Vertex:Set<Vertex>]()
        for (id,coordinates) in cuts {
            var path=[Vertex]()
            for i in stride(from:0,to:coordinates.count,by:2) {
                let p=Vertex(x:coordinates[i],y:coordinates[i+1])
                if path.last != p {path.append(p)}
            }
            if path.last==path.first {path.removeLast()}
            guard let last=path.last else{continue}
            var a=last
            for b in path {
                neighbors[a,default:[]].insert(b)
                neighbors[b,default:[]].insert(a)
                a=b
            }
            paths[id]=path
        }
        var runs=[[Vertex]:[CGPoint]](),result=[Int:[CGFloat]]()
        for id in paths.keys.sorted() {
            let path=paths[id]!
            var pins=path.indices.filter{neighbors[path[$0]]!.count != 2}
            // A stand-alone loop has no triple junctions.
            if pins.isEmpty {pins=[0]}
            var out=[CGFloat]()
            for (i,start) in pins.enumerated() {
                let end=pins[(i+1)%pins.count]
                let chain=start<end ? Array(path[start...end]):Array(path[start...]+path[...end])
                let points:[CGPoint]
                if let shared=runs.removeValue(forKey:chain) {
                    points=shared
                } else {
                    points=fair(chain.map(\.point))
                    runs[Array(chain.reversed())]=Array(points.reversed())
                }
                for p in points.dropLast() {
                    // Stabilize subpixel coordinates across CPU architectures.
                    out.append((p.x*100000).rounded()/100000)
                    out.append((p.y*100000).rounded()/100000)
                }
            }
            result[id]=out
        }
        return result
    }

    // Uniform arc-length samples prevent a dense staircase from pulling
    // the curve off course. Reflect about each endpoint to pin junctions.
    private static func fair(_ p:[CGPoint])->[CGPoint] {
        var length=[CGFloat](repeating:0,count:p.count)
        var low=p[0],high=p[0]
        for i in 1..<p.count {
            let dx=p[i].x-p[i-1].x,dy=p[i].y-p[i-1].y
            length[i]=length[i-1]+(dx*dx+dy*dy).squareRoot()
            low.x=min(low.x,p[i].x);low.y=min(low.y,p[i].y)
            high.x=max(high.x,p[i].x);high.y=max(high.y,p[i].y)
        }
        let total=length.last!
        guard p.count>2,total>=1 else{return p}
        let n=max(7,Int(ceil(total/0.35)))
        let step=total/CGFloat(n)
        var samples=[CGPoint](),j=1
        for i in 0...n {
            let t=CGFloat(i)*step
            while j<p.count-1 && length[j]<t {j+=1}
            let f=(t-length[j-1])/(length[j]-length[j-1])
            let a=p[j-1],b=p[j]
            samples.append(CGPoint(x:a.x+(b.x-a.x)*f,y:a.y+(b.y-a.y)*f))
        }
        func kernel(_ sigma:CGFloat)->[CGFloat] {
            let m=Int(4*sigma+0.5)
            let weights=(0...m).map{exp(-0.5*CGFloat($0*$0)/(sigma*sigma))}
            let sum=2*weights.reduce(0,+)-1
            return weights.map{$0/sum}
        }
        let sigma=min(3.8,total/5)/step
        let broad=kernel(sigma),tight=kernel(sigma*0.36)
        func extend(_ i:Int)->CGPoint {
            if i>=0 && i<=n {return samples[i]}
            let edge=i<0 ? 0:n
            let a=samples[edge],b=samples[2*edge-i]
            return CGPoint(x:2*a.x-b.x,y:2*a.y-b.y)
        }
        func filter(_ i:Int,_ k:[CGFloat])->CGPoint {
            var x=samples[i].x*k[0],y=samples[i].y*k[0]
            for t in 1..<k.count {
                let a=extend(i-t),b=extend(i+t)
                x+=(a.x+b.x)*k[t];y+=(a.y+b.y)*k[t]
            }
            return CGPoint(x:x,y:y)
        }
        var curve=[p[0]]
        for i in 1..<n {
            let a=filter(i,tight),b=filter(i,broad)
            let dx=b.x-a.x,dy=b.y-a.y
            let factor=min(1,1.05/max(0.001,(dx*dx+dy*dy).squareRoot()))
            let x=min(high.x,max(low.x,a.x+dx*factor))
            let y=min(high.y,max(low.y,a.y+dy*factor))
            curve.append(CGPoint(x:CGFloat(Float(x)),y:CGFloat(Float(y))))
        }
        curve.append(p.last!)
        return simplify(curve)
    }

    // Retain bends to within a small fraction of a screen pixel.
    private static func simplify(_ p:[CGPoint])->[CGPoint] {
        var result=[CGPoint]()
        func split(_ first:Int,_ last:Int) {
            let a=p[first],b=p[last],dx=b.x-a.x,dy=b.y-a.y
            var worst:CGFloat=0,at=first
            for i in (first+1)..<last {
                let x=p[i].x-a.x,y=p[i].y-a.y
                let error=dx==0 && dy==0 ? (x*x+y*y).squareRoot():abs(x*dy-y*dx)
                if error>worst {worst=error;at=i}
            }
            let scale=dx==0 && dy==0 ? 1:dx*dx+dy*dy
            if worst*worst>0.009*0.009*scale {
                split(first,at);split(at,last)
            } else {result.append(a)}
        }
        split(0,p.count-1)
        result.append(p.last!)
        // Remove residual nearly collinear samples at split boundaries.
        var cleaned=[result[0]],i=1
        while i<result.count-1 {
            let a=cleaned.last!,b=result[i],c=result[i+1]
            let dx=c.x-a.x,dy=c.y-a.y
            let cross=(b.x-a.x)*dy-(b.y-a.y)*dx
            let forward=(b.x-a.x)*(c.x-b.x)+(b.y-a.y)*(c.y-b.y)
            if dx != 0 && dy != 0 && forward>=0 && cross*cross<=0.5*0.009*0.009*(dx*dx+dy*dy) {
                i+=1
            }
            cleaned.append(result[i])
            i+=1
        }
        if i==result.count-1 {cleaned.append(result[i])}
        return cleaned
    }
}

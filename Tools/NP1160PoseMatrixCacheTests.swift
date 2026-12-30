import Foundation
import simd
@main struct NP1160PoseMatrixCacheTests{
    static func main(){
        var cache=NP1160PoseMatrixCache()
        let nodes=(0..<128).map{i -> simd_float4x4 in
            var m=simd_float4x4(simd_quatf(angle:Float(i)*0.17,axis:simd_normalize(SIMD3<Float>(1,2,3))))
            m.columns.0 *= 0.3+Float(i%7)*0.13;m.columns.1 *= 0.8;m.columns.2 *= 1.2
            m.columns.3=SIMD4(Float(i)*0.25,Float(i%8),2,1);return m
        }
        func bits(_ m:simd_float4x4)->[UInt32]{
            let columns=[m.columns.0,m.columns.1,m.columns.2,m.columns.3]
            return columns.flatMap{[$0.x.bitPattern,$0.y.bitPattern,$0.z.bitPattern,$0.w.bitPattern]}
        }
        var checks=0
        for _ in 0..<20{for (i,m) in nodes.enumerated(){
            guard let p=cache.resolve(index:i,matrix:{m})else{preconditionFailure("nonsingular")}
            precondition(bits(p.matrix)==bits(m));precondition(bits(p.normal)==bits(simd_transpose(simd_inverse(m))))
            checks+=32
        }}
        var revised=nodes[0];revised.columns.3.x=42;cache.clear()
        precondition(cache.resolve(index:0,matrix:{revised})?.matrix.columns.3.x==42)
        let zero=simd_float4x4(diagonal:SIMD4(0,0,0,1))
        precondition(cache.resolve(index:900,matrix:{zero})==nil)
        func benchmark(_ reuse:Bool)->(Double,Float){
            let t=ProcessInfo.processInfo.systemUptime
            var result:Float=0,local=NP1160PoseMatrixCache()
            for f in 0..<150{local.clear()
                for pass in 0..<25{for (i,m0) in nodes.enumerated(){
                    var m=m0;m.columns.3.y+=Float(f)*0.002
                    if reuse{if let p=local.resolve(index:i,matrix:{m}){result+=p.normal[Int(pass%3)][Int(i%3)]}}
                    else{result+=simd_transpose(simd_inverse(m))[Int(pass%3)][Int(i%3)]}
                }}
            }
            return ((ProcessInfo.processInfo.systemUptime-t)*1000,result)
        }
        let a=benchmark(false),b=benchmark(true)
        precondition(a.1.bitPattern==b.1.bitPattern)
        print("NP1160_POSE_CACHE_EXACT values=\(checks) old_ms=\(a.0) new_ms=\(b.0) checksum=\(b.1)")
    }
}

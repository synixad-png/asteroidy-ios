#if NP1160_NATIVE_CORE
import MetalKit
import simd
/// Set three original point-radiance rows once per terrain pass.
struct NP1160RelayLight {
    var a=SIMD4<Float>.zero,b=SIMD4<Float>.zero,c=SIMD4<Float>.zero
    var vortexCenter=SIMD4<Float>.zero,vortexAxis=SIMD4<Float>.zero,vortexParams=SIMD4<Float>.zero
    mutating func update(core:NP1160NativeSession,view:simd_float4x4,vortex:[Float]=[])throws{
        self=NP1160RelayLight()
        if vortex.count==56{
            vortexCenter=view.columns.3;vortexCenter.w=1
            vortexAxis=view*SIMD4(vortex[13],vortex[14],vortex[15],0)
            vortexParams=SIMD4(vortex[1],vortex[3],0,0)
        }
        try core.withRelayLights{rows in
            for i in stride(from:0,to:rows.count,by:4){
                var p=view*SIMD4(rows[i],rows[i+1],rows[i+2],1);p.w=rows[i+3]
                if i==0{a=p}else if i==4{b=p}else{c=p}
            }
        }
    }
    func bind(_ encoder:MTLRenderCommandEncoder){
        var copy=self;encoder.setFragmentBytes(&copy,length:MemoryLayout<Self>.stride,index:11)
    }
}
#endif

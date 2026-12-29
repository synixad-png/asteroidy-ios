import Foundation

/// Source GpuToon60.MaterialUniforms106. Artistic GLB/metal shaders have
/// separate authored materials and are not globally replaced by this policy.
struct NP1160SourceLightingSettings {
    var toon=true,pbr:Float=0.45,rim:Float=0.45
    init(){}
    init(core:NP1160NativeSession)throws{
        toon=try core.settings(.choice,id:17)>0
        pbr=try core.settings(.choice,id:24)>0 ? Float(core.settings(.raw,id:32))/100:0
        rim=try core.settings(.choice,id:25)>0 ? Float(core.settings(.raw,id:33))/100:0
    }
    var uniform:SIMD4<Float>{SIMD4(toon ? 1:0,pbr,rim,0)}
}

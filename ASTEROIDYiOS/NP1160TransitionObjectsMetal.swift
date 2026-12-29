#if NP1160_NATIVE_CORE
import MetalKit
import simd
import NP1160Core

/// Dynamic v909 objects borrow the already loaded orbital asset owners.
/// No duplicate hull / GLB / rock vertex uploads, no duplicate simulation.
final class NP1160TransitionObjectsMetal{
    enum Failure:Error{case source,metal}
    private let style:Int32,coin:NP1160StaticGLBMetal,rock:NP1160StaticGLBMetal?
    private let mirror:NP1160MirrorRockMetal?,triangle:NP1160TriangleRockMetal?,aether:NP1160AetherMetal?
    private let pilot:SourceHomeVanguard431
    private let ldr:MTLRenderPipelineState
    private let coinBound:SIMD4<Float>
    init(device:MTLDevice,style:Int32,coin:NP1160StaticGLBMetal,rock:NP1160StaticGLBMetal?,mirror:NP1160MirrorRockMetal?,
         triangle:NP1160TriangleRockMetal?,aether:NP1160AetherMetal?,pilot:SourceHomeVanguard431)throws{
        guard (0...5).contains(style) else{throw Failure.source}
        switch style{
        case 0,1,3:guard rock != nil else{throw Failure.source}
        case 2:guard mirror != nil else{throw Failure.source}
        case 4:guard triangle != nil else{throw Failure.source}
        case 5:guard aether != nil else{throw Failure.source}
        default:throw Failure.source
        }
        self.style=style;self.coin=coin;self.rock=rock;self.mirror=mirror;self.triangle=triangle;self.aether=aether;self.pilot=pilot
        coinBound=try coin.transitionCoinBound();ldr=try NP1160StaticGLBMetal.makePipeline(device:device,format:.bgra8Unorm).0
    }
    func encode(_ e:MTLRenderCommandEncoder,frame:NP1160TransitionFrame,renderFrame:NPRenderFrame,
                matrices:NP1160FrameMatrices,arena:CarbonisFXStreamingBuffers568,shadow:NP1160HomeTerrainMetal.Shadow,
                environment:NP1160FilmSkyMetal.Environment)throws{
        guard frame.style==style,Int(frame.rows[9])==pilot.shipType else{throw Failure.source}
        var f=renderFrame;f.clock=frame.rows[2];f.ship_type=Int32(frame.rows[9])
        try rock?.prepare(seconds:f.clock)
        let plan=try NP1160TransitionObjectPlan.plan(frame,coinBound:coinBound)
        let models=plan.map{q in simd_float4x4(columns:(q.columns[0],q.columns[1],q.columns[2],q.columns[3]))}
        if !models.isEmpty{
            guard let instance=arena.upload(models,as:.transitionObjects)else{throw Failure.metal}
            for (j,item) in plan.enumerated(){
                let offset=j*64
                if item.coin{
                    _=coin.encode(e,frame:f,matrices:matrices,instances:instance,offset:offset,count:1,variant:nil,
                                  shadow:shadow,environment:environment,itemFill:1.17,skyPipeline:ldr,tunnel:true)
                }else{switch style{
                case 0,1,3:
                    _=rock?.encode(e,frame:f,matrices:matrices,instances:instance,offset:offset,count:1,variant:item.variant,
                                  shadow:shadow,environment:environment,itemFill:style==0 ? 0.32:0,skyPipeline:ldr,tunnel:true)
                case 2:mirror?.encode(e,matrices:matrices,instances:instance,offset:offset,count:1,variant:item.variant,environment:environment,tunnel:true)
                case 4:
                    triangle?.body(e,matrices:matrices,time:f.clock,instances:instance,offset:offset,count:1,variant:item.variant)
                    triangle?.overlays(e,matrices:matrices,time:f.clock,instances:instance,offset:offset,count:1,shape:item.variant/3)
                case 5:aether?.combat(e,frame:f,matrices:matrices,shadow:shadow,instances:instance,offset:offset,count:1,variant:item.variant,tunnel:true)
                default:throw Failure.source
                }}
            }
        }
        try pilot.encodeTransitionCraft(e,frame:f,matrices:matrices,shadow:shadow,time:f.clock,boost:frame.rows[13]>0,hit:frame.rows[10]>0)
        if frame.rows[12]>0{
            let m=frame.columns(48)
            let second=NP1160FrameMatrices(view:matrices.view,projection:matrices.projection,
                                          pilot:simd_float4x4(columns:(m[0],m[1],m[2],m[3])))
            try pilot.encodeTransitionCraft(e,frame:f,matrices:second,shadow:shadow,time:f.clock,boost:frame.rows[14]>0,hit:frame.rows[11]>0)
        }
    }
}
#endif

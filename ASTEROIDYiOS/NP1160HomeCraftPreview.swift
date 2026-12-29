#if NP1160_NATIVE_CORE
import SwiftUI
import MetalKit
import simd
import NP1160Core
/// Source FighterScreen: original hero center, yaw/pitch/roll and scale;
/// shares the current native player hull/material/exhaust owner.
struct NP1160HomeCraftPreview:UIViewRepresentable{
    let ship:Int,failed:(String)->Void
    var center=SIMD2<Float>(855,355)
    var logicalSize=SIMD2<Float>(770,400)
    var craftScale:Float=120
    var roll:Float = -24, pitch:Float=51, yaw:Float=8, wobble:Float=12, plume:Float=0.22
    func makeCoordinator()->Coordinator{Coordinator(ship:ship,center:center,logicalSize:logicalSize,craftScale:craftScale,roll:roll,pitch:pitch,yaw:yaw,wobble:wobble,plume:plume,failed:failed)}
    func makeUIView(context:Context)->MTKView{
        let view=MTKView(frame:.zero,device:MTLCreateSystemDefaultDevice())
        view.isOpaque=false;view.backgroundColor = .clear;view.clearColor=MTLClearColor(red:0,green:0,blue:0,alpha:0)
        view.colorPixelFormat = .bgra8Unorm;view.depthStencilPixelFormat = .depth32Float;view.preferredFramesPerSecond=60
        context.coordinator.configure(view);return view
    }
    func updateUIView(_ uiView:MTKView,context:Context){context.coordinator.ship=ship;context.coordinator.craftScale=craftScale}
    final class Coordinator:NSObject,MTKViewDelegate{
        var ship:Int
        private let center,logicalSize:SIMD2<Float>
        var craftScale:Float
        private let roll,pitch,yaw,wobble,plume:Float
        private let failed:(String)->Void
        private var queue:MTLCommandQueue?,models=[Int:SourceHomeVanguard431](),device:MTLDevice?,errorSent=false
        private let start=ProcessInfo.processInfo.systemUptime
        init(ship:Int,center:SIMD2<Float>,logicalSize:SIMD2<Float>,craftScale:Float,roll:Float,pitch:Float,yaw:Float,wobble:Float,plume:Float,failed:@escaping(String)->Void){self.ship=ship;self.center=center;self.logicalSize=logicalSize;self.craftScale=craftScale;self.roll=roll;self.pitch=pitch;self.yaw=yaw;self.wobble=wobble;self.plume=plume;self.failed=failed}
        func configure(_ view:MTKView){device=view.device;queue=device?.makeCommandQueue();view.delegate=self}
        func mtkView(_ view:MTKView,drawableSizeWillChange size:CGSize){}
        func draw(in view:MTKView){
            guard let device,let queue,let pass=view.currentRenderPassDescriptor,let drawable=view.currentDrawable,let c=queue.makeCommandBuffer(),(0...2).contains(ship)else{return}
            do{
                if models[ship]==nil{models[ship]=try SourceHomeVanguard431(device:device,shipType:ship,nativeSource:true,nativeQueue:queue)}
                guard let model=models[ship],let e=c.makeRenderCommandEncoder(descriptor:pass)else{return}
                let t=Float(ProcessInfo.processInfo.systemUptime-start)
                func rot(_ d:Float,_ axis:SIMD3<Float>)->simd_float4x4{simd_float4x4(simd_quatf(angle:d*Float.pi/180,axis:axis))}
                var translate=matrix_identity_float4x4;translate.columns.3=SIMD4(center.x,center.y,0,1)
                let pose=translate*rot(roll+sin(t*0.35)*wobble,SIMD3(0,0,1))*rot(pitch,SIMD3(1,0,0))*rot(yaw,SIMD3(0,1,0))*simd_float4x4(diagonal:SIMD4(craftScale,-craftScale,craftScale,1))
                let p=simd_float4x4(columns:(SIMD4<Float>(2.0/logicalSize.x,0,0,0),SIMD4<Float>(0,-2.0/logicalSize.y,0,0),SIMD4<Float>(0,0,-1.0/4000.0,0),SIMD4<Float>(-2.0*center.x/logicalSize.x,2.0*center.y/logicalSize.y,0.5,1)))
                let matrices=NP1160FrameMatrices(view:matrix_identity_float4x4,projection:p,pilot:pose)
                var source=NPRenderFrame();source.clock=t;source.ship_type=Int32(ship);source.pilot_flame_power=plume;source.sun_x = -0.6;source.sun_y=0.8;source.sun_z=1.4
                do{try model.encodeHomeCraft(e,frame:source,matrices:matrices)}catch{e.endEncoding();throw error}
                e.endEncoding();c.present(drawable);c.commit()
            }catch{if !errorSent{errorSent=true;DispatchQueue.main.async{self.failed(String(describing:error))}}}
        }
    }
}
#endif

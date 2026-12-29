#if NP1160_NATIVE_CORE
import SwiftUI
import MetalKit
import simd
import NP1160Core
/// The source AtlasPlanetPreview860 uses a bounded orthographic projection and
/// original rotating meshes. No screenshot panels, substitute spheres or game
/// simulation are used. Only the currently visible planet family is owned.
struct NP1160AtlasPlanetPreview:UIViewRepresentable{
    let mission:Int32,core:NP1160NativeSession,failed:(String)->Void
    func makeCoordinator()->Coordinator{Coordinator(mission:mission,core:core,failed:failed)}
    func makeUIView(context:Context)->MTKView{
        let view=MTKView(frame:.zero,device:MTLCreateSystemDefaultDevice())
        view.isOpaque=false;view.backgroundColor = .clear;view.clearColor=MTLClearColor(red:0,green:0,blue:0,alpha:0)
        view.colorPixelFormat = .bgra8Unorm;view.depthStencilPixelFormat = .depth32Float;view.preferredFramesPerSecond=60
        context.coordinator.configure(view);return view
    }
    func updateUIView(_ uiView:MTKView,context:Context){context.coordinator.refreshMaterial();context.coordinator.select(mission)}
    final class Coordinator:NSObject,MTKViewDelegate{
        enum Planet{
            case home(NP1160HomeTerrainMetal),glb(NP1160StaticGLBMetal),aether(NP1160AetherMetal),amiga(NP1160LegacyRockMetal)
        }
        private let core:NP1160NativeSession
        private let failed:(String)->Void,lock=NSLock()
        private var mission:Int32,loadedFamily:Int32 = -1,generation=0,planet:Planet?,queue:MTLCommandQueue?,device:MTLDevice?,sky:NP1160FilmSkyMetal?,shadow:NP1160HomeTerrainMetal.Shadow?
        private var loading=false
        private var material=NP1160StaticGLBMetal.SourceMaterialSettings()
        private let start=ProcessInfo.processInfo.systemUptime
        init(mission:Int32,core:NP1160NativeSession,failed:@escaping(String)->Void){self.mission=mission;self.core=core;self.failed=failed}
        private func family(_ n:Int32)->Int32{min(6,max(0,(n-1)/4))}
        func refreshMaterial(){
            do{let m=try NP1160StaticGLBMetal.SourceMaterialSettings(core:core);lock.lock();material=m;lock.unlock()}catch{failed(String(describing:error))}
        }
        func configure(_ view:MTKView){
            refreshMaterial()
            guard let d=view.device,let q=d.makeCommandQueue()else{return}
            device=d;queue=q
            let td=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.depth32Float,width:1,height:1,mipmapped:false);td.storageMode = .private;td.usage=[.shaderRead,.renderTarget]
            guard let tex=d.makeTexture(descriptor:td)else{return}
            let z=SIMD4<Float>(repeating:0);shadow=NP1160HomeTerrainMetal.Shadow(map:tex,viewProjection:simd_float4x4(columns:(z,z,z,z)))
            view.delegate=self;select(mission)
        }
        func select(_ level:Int32){
            guard (1...25).contains(level),let d=device,let q=queue else{return}
            let f=family(level)
            lock.lock();mission=level
            if (loadedFamily==f && planet != nil)||(loadedFamily==f && loading){lock.unlock();return}
            generation+=1;let id=generation;loadedFamily=f;planet=nil;loading=true;lock.unlock()
            DispatchQueue.global(qos:.userInitiated).async{[weak self] in
                guard let self else{return}
                do{
                    self.lock.lock();let existing=self.sky;self.lock.unlock()
                    let sky=try existing ?? NP1160FilmSkyMetal(device:d,queue:q)
                    self.lock.lock();self.sky=sky;self.lock.unlock()
                    func done(_ p:Planet){self.lock.lock();if self.generation==id{self.planet=p;self.loading=false};self.lock.unlock()}
                    if f==0{done(.home(try NP1160HomeTerrainMetal.shared(device:d,queue:q)))}
                    else if f==5{done(.aether(try NP1160AetherMetal(device:d)))}
                    else if f==6{done(.amiga(try NP1160LegacyRockMetal(device:d,mission:25)))}
                    else{
                        let source:NP1160NativeAssets.Source=[.boreas,.mirror,.eclipse,.morph][Int(f)-1]
                        let p=try NP1160StaticGLBMetal.makePipeline(device:d)
                        NP1160VerifiedGLB.beginLoad(source){result in
                            do{done(.glb(try NP1160StaticGLBMetal(asset:result.get(),source:source,device:d,pipeline:p.0,depth:p.1)))}
                            catch{self.report(error,id:id)}
                        }
                    }
                }catch{self.report(error,id:id)}
            }
        }
        private func report(_ e:Error,id:Int){lock.lock();let current=generation==id;if current{loading=false};lock.unlock();if current{DispatchQueue.main.async{self.failed(String(describing:e))}}}
        func mtkView(_ view:MTKView,drawableSizeWillChange size:CGSize){}
        func draw(in view:MTKView){
            lock.lock();let m=planet,l=mission,s=sky,sh=shadow,id=generation,material=self.material;lock.unlock()
            guard let m,let s,let sh,let queue,let pass=view.currentRenderPassDescriptor,let drawable=view.currentDrawable,let c=queue.makeCommandBuffer(),let e=c.makeRenderCommandEncoder(descriptor:pass)else{return}
            let t=Float(ProcessInfo.processInfo.systemUptime-start),aspect:Float=550/309.375
            func rot(_ x:Float,_ axis:SIMD3<Float>)->simd_float4x4{simd_float4x4(simd_quatf(angle:x*Float.pi/180,axis:axis))}
            let rotation=simd_float4x4(diagonal:SIMD4<Float>(1,-1,1,1))*rot(-18,SIMD3(1,0,0))*rot((21...24).contains(l) ? 0:Float(l)*29+t*2.2,SIMD3(0,1,0))
            let projection=simd_float4x4(columns:(SIMD4(1/aspect,0,0,0),SIMD4(0,1,0,0),SIMD4(0,0,-1/60.0,0),SIMD4(0,0,0.5,1)))
            var frame=NPRenderFrame();frame.level=l;frame.clock=t;frame.shell_radius=15.78;frame.sun_x = -0.6;frame.sun_y=0.8;frame.sun_z=1.4
            do{
                let base=NP1160FrameMatrices(view:matrix_identity_float4x4,projection:projection,pilot:matrix_identity_float4x4)
                switch m{
                case .home(let home):
                    let sc:Float=0.78/1.4419674
                    home.encode(e,frame:frame,matrices:base,lavaPower:1,shadow:nil,atlasModel:rotation*simd_float4x4(diagonal:SIMD4(sc,sc,sc,1)))
                case .glb(let glb):
                    glb.sourceMaterial=material
                    try glb.prepare(seconds:t)
                    guard let model=glb.modelMatrix(radius:0.78)else{throw NP1160StaticGLBMetal.Failure.malformed("atlas planet radius")}
                    _=glb.encode(e,frame:frame,matrices:base,instances:nil,offset:0,count:1,variant:nil,shadow:sh,environment:s.environment(),atlasMatrix:rotation*model)
                case .aether(let aether):
                    let sc:Float=0.59/144.19674
                    aether.sky(e,frame:frame,matrices:base,rotation:rotation*simd_float4x4(diagonal:SIMD4(sc,sc,sc,1)),shadow:sh)
                case .amiga(let amiga):
                    let matrices=NP1160FrameMatrices(view:rotation,projection:projection,pilot:matrix_identity_float4x4)
                    amiga.planet(e,frame:frame,matrices:matrices,shadow:sh,environment:s.environment())
                }
                e.endEncoding();c.present(drawable);c.commit()
            }catch{e.endEncoding();report(error,id:id)}
        }
    }
}
#endif

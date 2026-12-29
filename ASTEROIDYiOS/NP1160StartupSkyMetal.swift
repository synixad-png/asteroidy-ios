#if NP1160_NATIVE_CORE
import MetalKit
import simd
/// Original seven SPACE LAB passes, reused for AETHER tunnel exit. No second
/// sky geometry or frame readback; original procedural star and noise streams.
final class NP1160StartupSkyMetal {
    enum Failure:Error{case source,metal}
    private struct U{
        var vp:simd_float4x4
        var eye,forward,right,up,sun,lens,coarseA,coarseB,viewport,exposure,motion:SIMD4<Float>
        init(_ s:NP1160StartupSkyState.Frame){vp=simd_float4x4(columns:(s.vp[0],s.vp[1],s.vp[2],s.vp[3]));eye=s.eye;forward=s.forward;right=s.right;up=s.up;sun=s.sun;lens=s.lens;coarseA=s.coarseA;coarseB=s.coarseB;viewport=s.viewport;exposure=s.exposure;motion=s.motion}
    }
    private let device:MTLDevice,stars:MTLBuffer,noise:MTLTexture
    private let sky,nebula,cloud,copy,star,adapt,tone:MTLRenderPipelineState
    private var gas,cloudColor,transmission,scene:MTLTexture?
    private var exposure:[MTLTexture],exposureIndex=0,state=NP1160StartupSkyState()
    private var quality=NP1160StartupQuality()
    func updateQuality(dt:Double,locked:Bool){quality.step(dt:dt,locked:locked)}
    private(set) var lastSeed=[Double](repeating:0,count:4)
    init(device:MTLDevice,source:NP1160NativeTransition?=nil,flight:NP1160NativeStartupFlight?=nil,sequence:NP1160NativeStartupSequence?=nil)throws{
        self.device=device
        guard (source?.style==5 || flight != nil || sequence != nil),let library=device.makeDefaultLibrary() else{throw Failure.source}
        func bytes<R>(_ attr:Int32,_ body:(UnsafeRawBufferPointer)throws->R)throws->R?{if let source{return try source.withData(attr+8,body)};if let flight{return try flight.withData(attr,body)};return try sequence?.withData(attr,body)}
        guard let st=try bytes(0,{r -> MTLBuffer in
            guard r.count==371950*40,let p=r.baseAddress,let b=device.makeBuffer(bytes:p,length:r.count,options:.storageModeShared)else{throw Failure.source};return b
        })else{throw Failure.source}
        stars=st
        let n=MTLTextureDescriptor();n.textureType = .type3D;n.pixelFormat = .rgba8Unorm;n.width=64;n.height=64;n.depth=64;n.storageMode = .shared;n.usage = .shaderRead
        guard let tx=device.makeTexture(descriptor:n)else{throw Failure.metal}
        guard try bytes(1,{r -> Bool in
            guard r.count==64*64*64*4,let p=r.baseAddress else{throw Failure.source}
            tx.replace(region:MTLRegionMake3D(0,0,0,64,64,64),mipmapLevel:0,slice:0,withBytes:p,bytesPerRow:64*4,bytesPerImage:64*64*4);return true
        })==true else{throw Failure.source}
        noise=tx
        func pipeline(_ name:String,_ format:MTLPixelFormat = .bgra8Unorm,add:Bool=false,points:Bool=false,mrt:Bool=false)throws->MTLRenderPipelineState{
            let d=MTLRenderPipelineDescriptor()
            guard let v=library.makeFunction(name:points ? "np1160SkyStarVertex":"np1160SkyScreen"),let f=library.makeFunction(name:"np1160Sky"+name)else{throw Failure.metal}
            d.vertexFunction=v;d.fragmentFunction=f
            d.colorAttachments[0].pixelFormat=format
            if mrt{d.colorAttachments[1].pixelFormat=format}
            if add{let a=d.colorAttachments[0]!;a.isBlendingEnabled=true;a.sourceRGBBlendFactor = .one;a.destinationRGBBlendFactor = .one;a.sourceAlphaBlendFactor = .one;a.destinationAlphaBlendFactor = .one}
            return try device.makeRenderPipelineState(descriptor:d)
        }
        sky=try pipeline("Space");nebula=try pipeline("Nebula",add:true);cloud=try pipeline("Cloud",mrt:true);copy=try pipeline("Copy")
        star=try pipeline("Stars",add:true,points:true);adapt=try pipeline("Exposure938",.rgba32Float);tone=try pipeline("Tone")
        func meter()throws->MTLTexture{let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba32Float,width:1,height:1,mipmapped:false);d.storageMode = .private;d.usage=[.shaderRead,.renderTarget];guard let t=device.makeTexture(descriptor:d)else{throw Failure.metal};return t}
        exposure=[try meter(),try meter()]
        guard MemoryLayout<U>.stride==240 else{throw Failure.source}
    }
    private func targets(width:Int,height:Int)throws{
        let gw=max(100,Int(Float(width)*quality.value)),gh=max(80,Int(Float(height)*quality.value))
        func make(_ w:Int,_ h:Int)throws->MTLTexture{let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.bgra8Unorm,width:w,height:h,mipmapped:false);d.storageMode = .private;d.usage=[.shaderRead,.renderTarget];guard let t=device.makeTexture(descriptor:d)else{throw Failure.metal};return t}
        if gas?.width != gw || gas?.height != gh{gas=try make(gw,gh);cloudColor=try make(gw,gh);transmission=try make(gw,gh)}
        if scene?.width != width || scene?.height != height{scene=try make(width,height)}
    }
    func render(_ command:MTLCommandBuffer,frame:NP1160TransitionFrame,target:MTLTexture)throws{
        guard let data=frame.finalSky,let camera=frame.precise else{throw Failure.source}
        let s=state.sample(sky:data,elapsed:camera[13],fov:camera[12],width:target.width,height:target.height)
        lastSeed=Array(data[0..<3])+[state.sourceTime]
        try encode(command,sample:s,target:target)
    }
    /// Preserve the source exposure ping-pong and star/noise resources across
    /// the last tunnel → final flight handoff.
    func render(_ command:MTLCommandBuffer,flight:NP1160NativeStartupFlight.Frame,target:MTLTexture)throws{
        let s=state.build(sky:flight.sky,time:flight.time,dt:flight.dt,actual:flight.actual,autoExposure:flight.exposure,fov:flight.fov,width:target.width,height:target.height)
        try encode(command,sample:s,target:target)
    }
    private func encode(_ command:MTLCommandBuffer,sample s:NP1160StartupSkyState.Frame,target:MTLTexture)throws{
        let width=target.width,height=target.height;try targets(width:width,height:height)
        guard let gas,let cloudColor,let transmission,let scene else{throw Failure.metal}
        var u=U(s)
        func encoder(_ target:MTLTexture,_ second:MTLTexture?=nil)throws->MTLRenderCommandEncoder{
            let d=MTLRenderPassDescriptor();d.colorAttachments[0].texture=target;d.colorAttachments[0].loadAction = .dontCare;d.colorAttachments[0].storeAction = .store
            if let second{d.colorAttachments[1].texture=second;d.colorAttachments[1].loadAction = .dontCare;d.colorAttachments[1].storeAction = .store}
            guard let e=command.makeRenderCommandEncoder(descriptor:d)else{throw Failure.metal};return e
        }
        func screen(_ e:MTLRenderCommandEncoder,_ p:MTLRenderPipelineState){e.setRenderPipelineState(p);e.setFragmentBytes(&u,length:MemoryLayout<U>.stride,index:0);e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3)}
        let e0=try encoder(gas);screen(e0,sky);screen(e0,nebula);e0.endEncoding()
        u.lens.w=s.cloudPhase
        let e1=try encoder(cloudColor,transmission);e1.setFragmentTexture(noise,index:0);screen(e1,cloud);e1.endEncoding()
        let e2=try encoder(scene);e2.setFragmentTexture(gas,index:0);e2.setFragmentTexture(cloudColor,index:1);screen(e2,copy)
        u.eye=s.starEye
        e2.setRenderPipelineState(star);e2.setVertexBuffer(stars,offset:0,index:0);e2.setVertexBytes(&u,length:MemoryLayout<U>.stride,index:1);e2.setFragmentBytes(&u,length:MemoryLayout<U>.stride,index:0);e2.setFragmentTexture(transmission,index:0);e2.drawPrimitives(type:.point,vertexStart:0,vertexCount:371950);e2.endEncoding()
        let next=1-exposureIndex,e3=try encoder(exposure[next]);e3.setFragmentTexture(scene,index:0);e3.setFragmentTexture(exposure[exposureIndex],index:1);screen(e3,adapt);e3.endEncoding();exposureIndex=next
        let e4=try encoder(target);e4.setFragmentTexture(scene,index:0);e4.setFragmentTexture(exposure[exposureIndex],index:1);screen(e4,tone);e4.endEncoding()
    }
}
#endif

#if NP1160_NATIVE_CORE
import MetalKit
import simd
/// Exact NP1160 authored film geometry and translated shader render graph.
/// Source staging and GPU targets are owned only for the film lifetime.
/// Do not switch startup to this path until fleet/station and handoff/audio
/// are integrated and the Apple build validates the Metal functions.
final class NP1160SolarFilmMetal {
    enum Failure:Error{case source,metal(String)}
    typealias Frame=NP1160NativeSolarFilm.Frame
    typealias Layout=NP1160SolarFilmShaderLayout
    struct Mesh{let vertices,indices:MTLBuffer;let count:Int}
    struct Target{let color:MTLTexture;let depth:MTLTexture?}
    typealias Objects = (MTLRenderCommandEncoder,Frame) throws -> Void
    let native:NP1160NativeSolarFilm
    private let device:MTLDevice,library:MTLLibrary,queue:MTLCommandQueue
    private var mesh=[Mesh](),maps=[String:MTLTexture]()
    private let arrivalMission:Int32?
    private(set) var arrivalCube:MTLTexture?
    private var pipes=[String:MTLRenderPipelineState]()
    private let repeatMip,clampMip,clampLinear,clampNearest,repeatX:MTLSamplerState
    private let depthWrite,depthOff:MTLDepthStencilState
    private var scene:Target!,copy:Target!,fog:Target!,tunnel:Target!,post:Target!,mask:Target!
    private let layouts=Layout.passes
    var originalNebula:MTLTexture{maps["space"]!}
    init(device:MTLDevice,queue:MTLCommandQueue,arrivalMission:Int32?=nil)throws{
        self.arrivalMission=arrivalMission;self.device=device;self.queue=queue;native=try NP1160NativeSolarFilm()
        guard let l=device.makeDefaultLibrary()else{throw Failure.metal("film library")};library=l
        func sampler(_ s:MTLSamplerAddressMode,_ t:MTLSamplerAddressMode,_ filter:MTLSamplerMinMagFilter,_ mip:MTLSamplerMipFilter)throws->MTLSamplerState{
            let d=MTLSamplerDescriptor();d.sAddressMode=s;d.tAddressMode=t;d.rAddressMode=t;d.minFilter=filter;d.magFilter=filter;d.mipFilter=mip
            guard let a=device.makeSamplerState(descriptor:d)else{throw Failure.metal("sampler")};return a
        }
        repeatMip=try sampler(.repeat,.repeat,.linear,.linear);clampMip=try sampler(.clampToEdge,.clampToEdge,.linear,.linear)
        clampLinear=try sampler(.clampToEdge,.clampToEdge,.linear,.notMipmapped);clampNearest=try sampler(.clampToEdge,.clampToEdge,.nearest,.notMipmapped)
        repeatX=try sampler(.repeat,.clampToEdge,.linear,.linear)
        let ds=MTLDepthStencilDescriptor();ds.depthCompareFunction = .less;ds.isDepthWriteEnabled=true
        guard let w=device.makeDepthStencilState(descriptor:ds)else{throw Failure.metal("depth")};depthWrite=w
        ds.depthCompareFunction = .always;ds.isDepthWriteEnabled=false
        guard let o=device.makeDepthStencilState(descriptor:ds)else{throw Failure.metal("depth off")};depthOff=o
        // Stream once. Near draws the exact subset against the first VBO.
        let nativePlanet=(arrivalMission ?? 0)>4
        for j:Int32 in 0..<(nativePlanet ? 0:arrivalMission == nil ? 10:1){
            let info=try native.mesh(j)
            let vb:MTLBuffer
            if info.sharesCaldera{guard let first=mesh.first else{throw Failure.source};vb=first.vertices}
            else{guard let b=try native.withMeshData(0,{raw in device.makeBuffer(bytes:raw.baseAddress!,length:raw.count,options:.storageModeShared)}) ?? nil else{throw Failure.metal("film vertices")};vb=b}
            guard let ib=try native.withMeshData(1,{raw in device.makeBuffer(bytes:raw.baseAddress!,length:raw.count,options:.storageModeShared)}) ?? nil else{throw Failure.metal("film indices")}
            mesh.append(Mesh(vertices:vb,indices:ib,count:info.indices));if j != 0 || arrivalMission != nil{native.releaseMesh()}
        }
        guard let prep=queue.makeCommandBuffer()else{throw Failure.metal("film setup")}
        let loader=MTKTextureLoader(device:device)
        for (id,name) in [(1,"rock"),(2,"lava"),(3,"hull"),(4,"normalTex"),(5,"rough"),(6,"hot"),(7,"clr"),(8,"nm"),(12,"logo")] where !nativePlanet{
            let t=try native.withAsset(Int32(id)){raw in try NP1160TextureLoader.load(device,Data(raw),[.SRGB:false,.generateMipmaps:true,.origin:MTKTextureLoader.Origin.topLeft],label:"intro asset \(id)")}
            guard let t else{throw Failure.source};maps[name]=t
        }
        for (id,name,w,h) in [(0,"grain",1024,1024),(11,"space",6144,1536)]{
            guard let t=try native.withAsset(Int32(id),{raw->MTLTexture in
                guard raw.count==w*h*3 else{throw Failure.source}
                let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba8Unorm,width:w,height:h,mipmapped:true);d.storageMode = .shared;d.usage = .shaderRead
                guard let t=device.makeTexture(descriptor:d)else{throw Failure.metal(name)}
                var rgba=[UInt8](repeating:255,count:w*h*4)
                for i in 0..<w*h{rgba[i*4]=raw[i*3];rgba[i*4+1]=raw[i*3+1];rgba[i*4+2]=raw[i*3+2]}
                rgba.withUnsafeBytes{t.replace(region:MTLRegionMake2D(0,0,w,h),mipmapLevel:0,withBytes:$0.baseAddress!,bytesPerRow:w*4)}
                return t
            })else{throw Failure.source};maps[name]=t
        }
        for (id,name,size) in [(9,"ash",160),(10,"mineral",128)] where !nativePlanet{
            guard let t=try native.withAsset(Int32(id),{raw->MTLTexture in
                guard raw.count==size*size*size else{throw Failure.source}
                let d=MTLTextureDescriptor();d.textureType = .type3D;d.pixelFormat = .r8Unorm;d.width=size;d.height=size;d.depth=size;d.mipmapLevelCount=Int(floor(log2(Double(size))))+1;d.storageMode = .shared;d.usage = .shaderRead
                guard let t=device.makeTexture(descriptor:d)else{throw Failure.metal(name)}
                t.replace(region:MTLRegionMake3D(0,0,0,size,size,size),mipmapLevel:0,slice:0,withBytes:raw.baseAddress!,bytesPerRow:size,bytesPerImage:size*size)
                return t
            })else{throw Failure.source};maps[name]=t
        }
        maps["cloud"]=maps["ash"]
        try mip(prep,["grain","space","ash","mineral"].compactMap{maps[$0]})
        // Bake both original material pairs, at the exact NP1160 dimensions.
        // Each offscreen row is stored in source GL order.
        for i in 0..<(nativePlanet ? 0:2){
            let w=i==0 ? 8192:4096,h=4096
            let a=try texture(w,h,.rgba8Unorm,mips:true),b=try texture(w,h,.rgba8Unorm,mips:true)
            let pass=MTLRenderPassDescriptor()
            pass.colorAttachments[0].texture=a;pass.colorAttachments[1].texture=b
            for j in 0...1{pass.colorAttachments[j].loadAction = .dontCare;pass.colorAttachments[j].storeAction = .store}
            guard let e=prep.makeRenderCommandEncoder(descriptor:pass)else{throw Failure.metal("material bake")}
            var u=NP1160SolarFilmUniforms();u.setInt("isHull",Int32(i));u.set("npOrientation1160",[1,Float(h),0,0])
            do{try draw(e,"material",u,format:.rgba8Unorm,depth:false,dual:true)}catch{e.endEncoding();throw error}
            e.endEncoding();try mip(prep,[a,b]);maps[i==0 ? "stoneMap":"paintMap"]=a;maps[i==0 ? "stoneN":"paintN"]=b
        }
        prep.commit();prep.waitUntilCompleted();guard prep.status == .completed else{throw Failure.metal("material bake GPU")}
        for key in ["hull","normalTex","rough","hot","mineral"]{maps.removeValue(forKey:key)}
        scene=try target(1920,900,depth:true);copy=try target(1920,900,depth:true,mips:true)
        if !nativePlanet{fog=try target(800,375,depth:false)};if arrivalMission==nil{tunnel=try target(1536,720,depth:true)}
        post=try target(1920,900,depth:false);mask=try target(960,450,depth:false,mips:true)
    }
    private func texture(_ w:Int,_ h:Int,_ f:MTLPixelFormat,mips:Bool=false)throws->MTLTexture{
        let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:f,width:w,height:h,mipmapped:mips);d.storageMode = .private;d.usage=[.shaderRead,.renderTarget]
        guard let t=device.makeTexture(descriptor:d)else{throw Failure.metal("film target \(w)x\(h)")};return t
    }
    private func target(_ w:Int,_ h:Int,depth:Bool,mips:Bool=false)throws->Target{
        Target(color:try texture(w,h,.rgba16Float,mips:mips),depth:depth ? try texture(w,h,.depth32Float):nil)
    }
    private func mip(_ c:MTLCommandBuffer,_ ts:[MTLTexture])throws{
        guard let b=c.makeBlitCommandEncoder()else{throw Failure.metal("film mip")}
        for t in ts{b.generateMipmaps(for:t)};b.endEncoding()
    }
    private func copyScene(_ c:MTLCommandBuffer,depth:Bool)throws{
        guard let b=c.makeBlitCommandEncoder()else{throw Failure.metal("film blit")}
        func blit(_ src:MTLTexture,_ dst:MTLTexture){b.copy(from:src,sourceSlice:0,sourceLevel:0,sourceOrigin:MTLOrigin(x:0,y:0,z:0),sourceSize:MTLSize(width:src.width,height:src.height,depth:1),to:dst,destinationSlice:0,destinationLevel:0,destinationOrigin:MTLOrigin(x:0,y:0,z:0))}
        blit(scene.color,copy.color);if depth{blit(scene.depth!,copy.depth!)}
        b.generateMipmaps(for:copy.color);b.endEncoding()
    }
    private func encoder(_ c:MTLCommandBuffer,_ t:Target,clear:Bool,color:MTLClearColor=MTLClearColor(red:0,green:0,blue:0,alpha:1))throws->MTLRenderCommandEncoder{
        let p=MTLRenderPassDescriptor();p.colorAttachments[0].texture=t.color;p.colorAttachments[0].loadAction=clear ? .clear:.load;p.colorAttachments[0].storeAction = .store;p.colorAttachments[0].clearColor=color
        if let d=t.depth{p.depthAttachment.texture=d;p.depthAttachment.loadAction=clear ? .clear:.load;p.depthAttachment.storeAction = .store;p.depthAttachment.clearDepth=1}
        guard let e=c.makeRenderCommandEncoder(descriptor:p)else{throw Failure.metal("film encoder")};e.setCullMode(.none)
        // The GL film's offscreen clip Y is inverted before viewport mapping.
        e.setFrontFacing(.clockwise)
        return e
    }
    private func pipeline(_ name:String,_ format:MTLPixelFormat,_ depth:Bool,_ dual:Bool)throws->MTLRenderPipelineState{
        let key="\(name):\(format.rawValue):\(depth):\(dual)"
        if let p=pipes[key]{return p}
        guard let l=layouts[name],let v=library.makeFunction(name:l.vertex.entry),let f=library.makeFunction(name:l.fragment.entry)else{throw Failure.metal("shader \(name)")}
        let p=MTLRenderPipelineDescriptor();p.vertexFunction=v;p.fragmentFunction=f
        p.colorAttachments[0].pixelFormat=format;if dual{p.colorAttachments[1].pixelFormat=format};if depth{p.depthAttachmentPixelFormat = .depth32Float}
        if name=="warp_trails"{let a=p.colorAttachments[0]!;a.isBlendingEnabled=true;a.sourceRGBBlendFactor = .one;a.destinationRGBBlendFactor = .one;a.sourceAlphaBlendFactor = .one;a.destinationAlphaBlendFactor = .one}
        let specs:[String:(Int,[String:(Int,MTLVertexFormat)])]=[
            "ship_planet":(13,["pos":(0,.float3),"nor":(3,.float3),"colour":(6,.float3),"st":(9,.float2),"occ":(11,.float2)]),
            "engine_rocks":(7,["pos":(0,.float3),"nor":(3,.float3),"kind":(6,.float)]),
            "canyon":(10,["pos":(0,.float3),"nor":(3,.float3),"data":(7,.float3)]),
            "portal":(8,["pos":(0,.float3),"nor":(3,.float3),"st":(6,.float2)]),
            "warp_tunnel":(5,["pos":(0,.float3),"ring":(3,.float2)]),
            "warp_trails":(6,["pos":(0,.float3),"side":(3,.float2),"temp":(5,.float)])]
        if let (stride,attrs)=specs[name]{
            let vd=MTLVertexDescriptor();vd.layouts[1].stride=stride*4
            for (n,i) in l.attrs{guard let a=attrs[n]else{throw Failure.source};vd.attributes[i].format=a.1;vd.attributes[i].offset=a.0*4;vd.attributes[i].bufferIndex=1}
            p.vertexDescriptor=vd
        }
        let state=try device.makeRenderPipelineState(descriptor:p);pipes[key]=state;return state
    }
    private func draw(_ e:MTLRenderCommandEncoder,_ name:String,_ u:NP1160SolarFilmUniforms,format:MTLPixelFormat = .rgba16Float,depth:Bool,writeDepth:Bool=false,dual:Bool=false,mesh id:Int?=nil,cull:Bool=false,overrides:[String:MTLTexture]=[:])throws{
        guard let l=layouts[name]else{throw Failure.source}
        e.setRenderPipelineState(try pipeline(name,format,depth,dual));e.setDepthStencilState(writeDepth ? depthWrite:depthOff);e.setCullMode(cull ? .back:.none)
        for (stage,vertex) in [(l.vertex,true),(l.fragment,false)]{
            let data=u.pack(stage)
            if !data.isEmpty{data.withUnsafeBytes{if vertex{e.setVertexBytes($0.baseAddress!,length:$0.count,index:0)}else{e.setFragmentBytes($0.baseAddress!,length:$0.count,index:0)}}}
            for (key,index) in stage.textures{
                guard let t=overrides[key] ?? maps[key]else{throw Failure.metal("missing \(name).\(key)")}
                let sampler:MTLSamplerState
                if ["depth","escortDepth1088","depthTex"].contains(key){sampler=clampNearest}
                else if key=="space"{sampler=repeatX}
                else if ["env","scene","maskTex"].contains(key){sampler=t.mipmapLevelCount>1 ? clampMip:clampLinear}
                else if ["vapor","src"].contains(key){sampler=clampLinear}
                else{sampler=repeatMip}
                if vertex{e.setVertexTexture(t,index:index);e.setVertexSamplerState(sampler,index:index)}
                else{e.setFragmentTexture(t,index:index);e.setFragmentSamplerState(sampler,index:index)}
            }
        }
        if let id{let m=mesh[id];e.setVertexBuffer(m.vertices,offset:0,index:1);e.drawIndexedPrimitives(type:.triangle,indexCount:m.count,indexType:.uint32,indexBuffer:m.indices,indexBufferOffset:0)}
        else{e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3)}
    }
    private func screen(_ c:MTLCommandBuffer,target:Target,clear:Bool,_ name:String,_ u:NP1160SolarFilmUniforms,overrides:[String:MTLTexture]=[:],rect:SIMD4<Float>?=nil)throws{
        let e=try encoder(c,target,clear:clear)
        defer{e.endEncoding()}
        var uniforms=u;if let r=rect{uniforms.viewport(r,width:target.color.width,height:target.color.height)}
        try draw(e,name,uniforms,format:target.color.pixelFormat,depth:target.depth != nil,overrides:overrides)
    }
    typealias ArrivalObjects=(MTLRenderCommandEncoder,NP1160NativeSolarFilm.Arrival)throws->Void
    func prepareArrivalMirror(_ c:MTLCommandBuffer)throws{
        guard let mission=arrivalMission,(9...12).contains(mission),arrivalCube==nil else{return}
        let d=MTLTextureDescriptor.textureCubeDescriptor(pixelFormat:.rgba8Unorm,size:512,mipmapped:false);d.storageMode = .private;d.usage=[.shaderRead,.renderTarget]
        guard let cube=device.makeTexture(descriptor:d)else{throw Failure.metal("arrival reflection cube")}
        let dirs:[SIMD3<Float>]=[SIMD3(1,0,0),SIMD3(-1,0,0),SIMD3(0,1,0),SIMD3(0,-1,0),SIMD3(0,0,1),SIMD3(0,0,-1)]
        let ups:[SIMD3<Float>]=[SIMD3(0,-1,0),SIMD3(0,-1,0),SIMD3(0,0,1),SIMD3(0,0,-1),SIMD3(0,-1,0),SIMD3(0,-1,0)]
        for i in 0..<6{
            let z=dirs[i],y=ups[i],x=simd_cross(z,y)
            let pass=MTLRenderPassDescriptor();pass.colorAttachments[0].texture=cube;pass.colorAttachments[0].slice=i
            pass.colorAttachments[0].loadAction = .dontCare;pass.colorAttachments[0].storeAction = .store
            guard let e=c.makeRenderCommandEncoder(descriptor:pass)else{throw Failure.metal("arrival cube face")}
            var u=NP1160SolarFilmUniforms();u.set("npOrientation1160",[1,512,0,0]);u.set("faceBasis",[x.x,x.y,x.z,y.x,y.y,y.z,z.x,z.y,z.z])
            do{try draw(e,"arrival_mirror",u,format:.rgba8Unorm,depth:false)}catch{e.endEncoding();throw error}
            e.endEncoding()
        }
        arrivalCube=cube
    }
    /// Source orbitOnly film graph: actual destination, real camera, planet-specific
    /// props, depth-aware smoke and lens, never the opening flagship/portal.
    func renderArrival(_ c:MTLCommandBuffer,drawable:MTLTexture,frame:NP1160NativeSolarFilm.Arrival,
                       world:ArrivalObjects,pilot:ArrivalObjects,exhaust:ArrivalObjects)throws{
        guard arrivalMission==Int32(frame.mission) else{throw Failure.source}
        let r=NP1160SolarFilmUniforms.arrivalRows(frame.rows,width:drawable.width,height:drawable.height),dest=Target(color:drawable,depth:nil)
        let viewport=SIMD4(r[16],r[17],r[18],r[19]),home=frame.mission<=4
        var output=NP1160SolarFilmUniforms.original(r,offscreen:false,height:drawable.height)
        let u=NP1160SolarFilmUniforms.original(r,offscreen:true,height:scene.color.height)
        let e=try encoder(c,scene,clear:true)
        do{
            try draw(e,home ? "background":"arrival_background",u,depth:true)
            if home{var p=u;p.model(r,base:156);p.setInt("ship",0);p.set("portalStrength1065",0);try draw(e,"ship_planet",p,depth:true,writeDepth:true,mesh:0,cull:true)}
            try world(e,frame)
        }catch{e.endEncoding();throw error}
        e.endEncoding()
        if home{try copyScene(c,depth:true);try screen(c,target:fog,clear:true,"arrival_smoke",u,overrides:["depth":copy.depth!]);try screen(c,target:scene,clear:false,"composite",u,overrides:["env":copy.color,"vapor":fog.color])}
        if r[15]>0{try copyScene(c,depth:false);try screen(c,target:scene,clear:false,"blur",u,overrides:["env":copy.color])}
        let hull=try encoder(c,scene,clear:false)
        do{try pilot(hull,frame);try exhaust(hull,frame)}catch{hull.endEncoding();throw error};hull.endEncoding()
        try copyScene(c,depth:true)
        try screen(c,target:post,clear:true,"finish",u,overrides:["scene":copy.color,"escortDepth1088":copy.depth!])
        try screen(c,target:mask,clear:true,"mask",u,overrides:["depthTex":copy.depth!]);try mip(c,[mask.color])
        output.set("sun",Array(r[396..<398]));try screen(c,target:dest,clear:true,"lens",output,overrides:["src":post.color,"maskTex":mask.color],rect:viewport)
    }
    /// Objects must come from the existing original ship/station owners using
    /// the exact camera packet and infinite depth, not a second approximate model.
    func render(_ c:MTLCommandBuffer,drawable:MTLTexture,seconds:Double,handoff:Bool,station:Objects,escorts:Objects)throws{
        let f=try native.frame(seconds:seconds,width:drawable.width,height:drawable.height,handoff:handoff),r=f.rows
        let dest=Target(color:drawable,depth:nil),viewport=f.frameRect
        var output=NP1160SolarFilmUniforms.original(r,offscreen:false,height:drawable.height)
        if f.shot>=2{try screen(c,target:dest,clear:true,"logo",output,rect:viewport);return}
        var u=NP1160SolarFilmUniforms.original(r,offscreen:true,height:scene.color.height)
        if f.shot==0{
            let e=try encoder(c,scene,clear:true)
            do{
                try draw(e,"background",u,depth:true)
                if r[10]>0{var p=u;p.model(r,base:156);p.setInt("ship",0);p.set("portalStrength1065",0);try draw(e,"ship_planet",p,depth:true,writeDepth:true,mesh:r[406]>0 ? 1:0,cull:true)}
                var rock=u;rock.model(r,base:144);rock.set("portalStrength1065",0)
                try draw(e,"engine_rocks",rock,depth:true,writeDepth:true,mesh:3,cull:true)
                if r[405]>0{try draw(e,"canyon",rock,depth:true,writeDepth:true,mesh:5,cull:true)}
                if r[10]>0{var p=u;p.model(r,base:168);p.set("surface",0);try draw(e,"portal",p,depth:true,writeDepth:true,mesh:6);p.set("surface",1);try draw(e,"portal",p,depth:true,writeDepth:true,mesh:7)}
                if r[11]>0{try station(e,f)}
            }catch{e.endEncoding();throw error}
            e.endEncoding()
            if r[404]>0{
                try copyScene(c,depth:true)
                try screen(c,target:fog,clear:true,"smoke",u,overrides:["depth":copy.depth!])
                try screen(c,target:scene,clear:false,"composite",u,overrides:["env":copy.color,"vapor":fog.color])
            }
            if r[15]>0{try copyScene(c,depth:false);try screen(c,target:scene,clear:false,"blur",u,overrides:["env":copy.color])}
        }else{
            let e=try encoder(c,tunnel,clear:true,color:MTLClearColor(red:0.004,green:0.036,blue:0.16,alpha:1))
            do{
                try draw(e,"warp_tunnel",u,depth:true,writeDepth:true,mesh:8)
                for k in 0..<5 where r[32+35+13*k]>0.5{var p=u;p.model(r,base:192+12*k);p.set("power",1.04);p.set("surface",0);try draw(e,"portal",p,depth:true,writeDepth:true,mesh:6)}
                try draw(e,"warp_trails",u,depth:true,writeDepth:true,mesh:9)
            }catch{e.endEncoding();throw error}
            e.endEncoding();try screen(c,target:scene,clear:true,"warp_jump",u,overrides:["env":tunnel.color])
        }
        let e=try encoder(c,scene,clear:false)
        do{
            if f.shot==0 && f.escortMask != 0{try escorts(e,f)}
            u.flagship(r)
            try draw(e,"ship_planet",u,depth:true,writeDepth:true,mesh:2)
            try draw(e,"engine_rocks",u,depth:true,writeDepth:true,mesh:4)
        }catch{e.endEncoding();throw error}
        e.endEncoding()
        let lens=r[9]>0
        try copyScene(c,depth:lens)
        if lens{
            try screen(c,target:post,clear:true,"finish",u,overrides:["scene":copy.color,"escortDepth1088":copy.depth!])
            try screen(c,target:mask,clear:true,"mask",u,overrides:["depthTex":copy.depth!]);try mip(c,[mask.color])
            output.set("sun",Array(r[396..<398]));try screen(c,target:dest,clear:true,"lens",output,overrides:["src":post.color,"maskTex":mask.color],rect:viewport)
        }else{
            if f.shot==1{output.setInt("escortCount1088",0)}
            try screen(c,target:dest,clear:true,"finish",output,overrides:["scene":copy.color,"escortDepth1088":copy.depth!],rect:viewport)
        }
    }
}
#endif

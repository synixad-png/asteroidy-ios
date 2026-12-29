#if NP1160_NATIVE_CORE
import MetalKit
import simd
import NP1160Core
/// Source NP966/967 rigid-child hull breakup and original 12-step volumetric
/// LANCE fireballs. Reuses live fighter mesh/skin; no replacement hull.
final class NP1160FractureMetal{
    enum Failure:Error{case malformed,metal}
    private struct Uniforms{var view,projection:simd_float4x4;var light,fill:SIMD4<Float>}
    private struct Draw{let kind:Int,age:Float,full:Bool,offset:Int}
    private let fighter:NP1160EnemyHullMetal
    private let groups,lod,caps:MTLBuffer
    private let fighterPipe,capPipe,otherPipe:MTLRenderPipelineState
    let cloudPipe:MTLRenderPipelineState
    private let solidDepth:MTLDepthStencilState
    let cloudDepth:MTLDepthStencilState
    private var otherMeshes:[Int:MTLBuffer]=[:]
    private var frameBuffer:MTLBuffer?,draws:[Draw]=[]
    private var cloudCount=0,cloudOffset=0
    init(device:MTLDevice,core:NP1160NativeSession,level:Int32,fighter:NP1160EnemyHullMetal)throws{
        self.fighter=fighter
        func upload(_ kind:Int,_ part:Int)throws->MTLBuffer{
            try core.withFractureAsset(kind:Int32(kind),part:Int32(part)){a in
                guard a.count>0,let b=device.makeBuffer(bytes:a.baseAddress!,length:a.count,options:[]) else{throw Failure.malformed}
                return b
            }
        }
        let g=try upload(0,0),l=try upload(0,1),c=try upload(0,2)
        groups=g;lod=l;caps=c
        guard g.length==fighter.count*8,l.length%12==0,c.length%96==0 else{throw Failure.malformed}
        let tier=min(5,max(0,(Int(level)-1)/4))
        let robot=1+2*(((17...20).contains(level)) ? 4:((13...16).contains(level)) ? 3:((9...12).contains(level)) ? 2:((5...8).contains(level)) ? 1:0)
        var kinds=[robot,robot+1,32+tier]
        if level==24{kinds += [30,31]}
        else if level%4==0 && level<24{kinds.append(20+tier)}
        var meshes:[Int:MTLBuffer]=[:]
        for k in kinds{let b=try upload(k,0);guard b.length%144==0 else{throw Failure.malformed};meshes[k]=b}
        let lib=try device.makeDefaultLibrary(bundle:.main)
        func pipe(_ vertex:String,_ fragment:String,_ alpha:Bool=false)throws->MTLRenderPipelineState{
            let d=MTLRenderPipelineDescriptor()
            d.vertexFunction=lib.makeFunction(name:vertex);d.fragmentFunction=lib.makeFunction(name:fragment)
            guard d.vertexFunction != nil,d.fragmentFunction != nil else{throw Failure.metal}
            d.colorAttachments[0].pixelFormat = NP1160SceneFormat.main(level);d.depthAttachmentPixelFormat = .depth32Float
            if alpha{d.colorAttachments[0].isBlendingEnabled=true;d.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
                d.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha}
            return try device.npMakeRenderPipelineState(descriptor:d)
        }
        fighterPipe=try pipe("np1160FractureFighter","np1160FractureFrag")
        capPipe=try pipe("np1160FractureCap","np1160FractureFrag")
        otherPipe=try pipe("np1160FractureOther","np1160FractureFrag")
        cloudPipe=try pipe("np1160WreckCloudVertex","np1160WreckCloudFragment",true)
        let ds=MTLDepthStencilDescriptor();ds.depthCompareFunction = .lessEqual;ds.isDepthWriteEnabled=true
        guard let sd=device.makeDepthStencilState(descriptor:ds) else{throw Failure.metal};solidDepth=sd
        ds.isDepthWriteEnabled=false;guard let cd=device.makeDepthStencilState(descriptor:ds) else{throw Failure.metal};cloudDepth=cd
        otherMeshes=meshes
    }
    func prepare(core:NP1160NativeSession,arena:CarbonisFXStreamingBuffers568)throws{
        frameBuffer=nil;draws.removeAll(keepingCapacity:true);cloudCount=0;cloudOffset=0
        try core.withFractureFrame{a in
            if a.isEmpty{return}
            guard a.allSatisfy({$0.isFinite}),let stream=arena.upload(a,as:.fractureRows) else{throw Failure.malformed}
            let count=Int(a[0]);cloudCount=Int(a[1]);cloudOffset=(4+count*488)*4
            for i in 0..<count{
                let k=4+i*488,kind=Int(a[k])
                if kind != 0 && otherMeshes[kind]==nil{throw Failure.malformed}
                draws.append(Draw(kind:kind,age:a[k+1],full:a[k+3]>0.5,offset:k*4))
            }
            frameBuffer=stream
        }
    }
    func encodeHull(_ e:MTLRenderCommandEncoder,frame:NPRenderFrame,matrices:NP1160FrameMatrices){
        guard let frameBuffer,!draws.isEmpty else{return}
        var u=Uniforms(view:matrices.view,projection:matrices.projection,
                       light:matrices.view*SIMD4(frame.sun_x,frame.sun_y,frame.sun_z,0),
                       fill:(9...12).contains(frame.level) ? SIMD4(0.41,0.45,0.48,1):SIMD4(0.31,0.34,0.36,1))
        e.setCullMode(.none);e.setDepthStencilState(solidDepth)
        e.setVertexBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        e.setFragmentBytes(&u,length:MemoryLayout<Uniforms>.stride,index:1)
        e.setFragmentTexture(fighter.texture,index:0)
        for draw in draws{
            e.setVertexBuffer(frameBuffer,offset:draw.offset,index:2)
            if draw.kind==0{
                e.npSetRenderPipelineState(fighterPipe);e.setVertexBuffer(fighter.mesh,offset:0,index:0)
                e.setVertexBuffer(groups,offset:0,index:3)
                if draw.full{e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:fighter.count)}
                else{e.drawIndexedPrimitives(type:.triangle,indexCount:lod.length/4,indexType:.uint32,indexBuffer:lod,indexBufferOffset:0)}
                if draw.age>0.035{
                    e.npSetRenderPipelineState(capPipe);e.setVertexBuffer(caps,offset:0,index:0)
                    e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:caps.length/32)
                }
            }else if let b=otherMeshes[draw.kind]{
                e.npSetRenderPipelineState(otherPipe);e.setVertexBuffer(b,offset:0,index:0)
                e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:b.length/48)
            }
        }
    }
    func encodeClouds(_ e:MTLRenderCommandEncoder,matrices:NP1160FrameMatrices){
        guard let frameBuffer,cloudCount>0 else{return}
        var u=(matrices.view,matrices.projection,SIMD4<Float>(0.3,0,0,0))
        e.npSetRenderPipelineState(cloudPipe);e.setDepthStencilState(cloudDepth);e.setCullMode(.none)
        e.setVertexBuffer(frameBuffer,offset:cloudOffset,index:0)
        e.setVertexBytes(&u,length:144,index:1)
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:6,instanceCount:cloudCount)
    }
}
#endif

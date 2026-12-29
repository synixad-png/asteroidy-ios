#if NP1160_NATIVE_CORE
import MetalKit
import simd
import NP1160Core

/// NP1107/1115/1155 source volumetric exhaust, one instanced proxy stream
/// sorted after opaque geometry. Each nozzle outputs the first luminous
/// sample's actual depth; no billboard or additive-only fake exhaust.
final class NP1160EnemyExhaustMetal {
    enum Failure:Error {case metal}
    struct Jet {
        var mv:simd_float4x4
        var rootLength,axisRadius,basisAperture,eyePhase,style:SIMD4<Float>
    }
    struct RelayJet {let model:simd_float4x4;let length,strength,clock:Float}
    private struct Batch {let matrix:simd_float4x4,asset:Int;let z:Float;let index:Int}
    private struct OrderedJet {let jet:Jet;let key:Float;let index:Int}
    private let pipeline:MTLRenderPipelineState,reflectedPipeline:MTLRenderPipelineState?,depth:MTLDepthStencilState
    private var packed=[Jet](),ranges:[Int:Range<Int>]=[:],buffer:MTLBuffer?
    private var bossRows:[Float]=[]
    private var crabRows:[Float]=[]
    private var batches:[Batch]=[],ordered:[OrderedJet]=[],jets:[Jet]=[]
    init(device:MTLDevice,reflection:Bool,format:MTLPixelFormat = .bgra8Unorm)throws{
        let library=try device.makeDefaultLibrary(bundle:.main)
        func make(_ reflected:Bool)throws->MTLRenderPipelineState{
        let d=MTLRenderPipelineDescriptor()
        d.vertexFunction=library.makeFunction(name:"np1160ExhaustVertex")
        d.fragmentFunction=library.makeFunction(name:"np1160ExhaustFragment")
        guard d.vertexFunction != nil,d.fragmentFunction != nil else{throw Failure.metal}
        d.depthAttachmentPixelFormat = reflected ? .depth32Float_stencil8:.depth32Float
        if reflected{d.stencilAttachmentPixelFormat = .depth32Float_stencil8}
        d.colorAttachments[0].pixelFormat = reflected ? .bgra8Unorm:format
        d.colorAttachments[0].writeMask=[.red,.green,.blue]
        d.colorAttachments[0].isBlendingEnabled=true
        d.colorAttachments[0].sourceRGBBlendFactor = .one
        d.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
        return try device.npMakeRenderPipelineState(descriptor:d)
        }
        pipeline=try make(false);reflectedPipeline=reflection ? try make(true):nil
        let stencil=MTLDepthStencilDescriptor()
        stencil.depthCompareFunction = .lessEqual;stencil.isDepthWriteEnabled=false
        guard let state=device.makeDepthStencilState(descriptor:stencil) else{throw Failure.metal}
        depth=state
    }
    private func build(frame:NPRenderFrame,matrices:NP1160FrameMatrices,
                       actors:UnsafeBufferPointer<NPRenderActor>,cargoModel:simd_float4x4?,
                       traffic:NP1160NativeTraffic?,core:NP1160NativeSession,relayJets:[RelayJet],
                       pane:NP1160MirrorPlanarMetal.ViewPlan?)throws{
        func visible(_ model:simd_float4x4,_ localRadius:Float)->Bool{
            guard let pane else{return true}
            let p=model.columns.3,x=model.columns.0,y=model.columns.1,z=model.columns.2
            let scale=max(simd_length(SIMD3(x.x,x.y,x.z)),max(simd_length(SIMD3(y.x,y.y,y.z)),simd_length(SIMD3(z.x,z.y,z.z))))
            return pane.visible(SIMD3(p.x,p.y,p.z),radius:scale*localRadius)
        }
        batches.removeAll(keepingCapacity:true);jets.removeAll(keepingCapacity:true);bossRows.removeAll(keepingCapacity:true);crabRows.removeAll(keepingCapacity:true)
        let fighterAxis=SIMD3<Float>(0,-1,0),cargoAxis=SIMD3<Float>(-1,0,0)
        let cargoNozzles=traffic.map{NP1160EngineFits.cargo(sockets:$0.sockets,canonical:$0.canonical)} ?? []
        for (index,a) in actors.enumerated() where a.matrix_kind==2 && (a.flags&64)==0{
            let asset=Int(a.asset_variant)
            guard let first=NP1160EngineFits.source[asset]?.first else{continue}
            let model=simd_float4x4(columns:(SIMD4(a.m0,a.m1,a.m2,a.m3),SIMD4(a.m4,a.m5,a.m6,a.m7),
                SIMD4(a.m8,a.m9,a.m10,a.m11),SIMD4(a.m12,a.m13,a.m14,a.m15)))
            if !visible(model,4){continue}
            let mv=matrices.view*model
            let root=first.root+fighterAxis*(NP1160EngineFits.length(first,clock:frame.clock,index:0)*0.5)
            let z=(mv*SIMD4(root.x,root.y,root.z,1)).z
            batches.append(Batch(matrix:mv,asset:asset,z:z,index:index))
        }
        if let cargoModel,let first=cargoNozzles.first,visible(cargoModel,25){
            let mv=matrices.view*cargoModel
            let root=first.root+cargoAxis*(NP1160EngineFits.cargoLength(clock:frame.clock,index:0,mission:frame.level)*0.5)
            let z=(mv*SIMD4(root.x,root.y,root.z,1)).z
            batches.append(Batch(matrix:mv,asset:-1,z:z,index:actors.count))
        }
        if pane==nil,let first=cargoNozzles.first{
            for (index,a) in actors.enumerated() where a.matrix_kind==4 && a.flags&128 != 0{
                let model=simd_float4x4(columns:(SIMD4(a.m0,a.m1,a.m2,a.m3),SIMD4(a.m4,a.m5,a.m6,a.m7),
                    SIMD4(a.m8,a.m9,a.m10,a.m11),SIMD4(a.m12,a.m13,a.m14,a.m15)))
                let mv=matrices.view*model,root=first.root+cargoAxis*(NP1160EngineFits.cargoLength(clock:frame.clock,index:0,mission:frame.level)*0.5)
                let z=(mv*SIMD4(root.x,root.y,root.z,1)).z
                batches.append(Batch(matrix:mv,asset:-1,z:z,index:index))
            }
        }
        try core.withBossEngines{a in
            guard !a.isEmpty else{return}
            guard a.allSatisfy({$0.isFinite}) else{throw Failure.metal}
            bossRows.append(contentsOf:a)
            let model=simd_float4x4(columns:(SIMD4(a[0],a[1],a[2],a[3]),SIMD4(a[4],a[5],a[6],a[7]),
                SIMD4(a[8],a[9],a[10],a[11]),SIMD4(a[12],a[13],a[14],a[15])))
            guard visible(model,25) else{return}
            let mv=matrices.view*model,root=SIMD3(a[16],a[17],a[18])+SIMD3(a[20],a[21],a[22])*(a[19]*0.5)
            let z=(mv*SIMD4(root.x,root.y,root.z,1)).z
            batches.append(Batch(matrix:mv,asset:-2,z:z,index:actors.count+1))
        }
        for (i,r) in relayJets.enumerated() where r.length>0 && r.strength>0{
            if !visible(r.model,7){continue}
            let mv=matrices.view*r.model
            let root=SIMD3<Float>(-0.52,0.009,-0.52)+fighterAxis*(r.length*0.5)
            let z=(mv*SIMD4(root.x,root.y,root.z,1)).z
            batches.append(Batch(matrix:mv,asset:-3-i,z:z,index:actors.count+2+i))
        }
        if pane==nil{
            try core.withSpecialFrame{rows in
                for i in stride(from:0,to:rows.count,by:20) where rows[i+16]==2{
                    let model=NP1160SpecialMetal.matrix(rows,i),mv=matrices.view*model
                    let length:Float=9.5+0.9*sin(rows[i+17]*28+rows[i+18])
                    let root=SIMD4<Float>(0,-9.92-length*0.5,0,1)
                    let index=crabRows.count/3
                    crabRows.append(contentsOf:[length,rows[i+18],rows[i+19]])
                    batches.append(Batch(matrix:mv,asset:-3-relayJets.count-index,z:(mv*root).z,index:actors.count+2+relayJets.count+index))
                }
            }
        }
        // Exactly the PC stable ship-batch order then stable parallel-jet
        // cross-section order; plume length cannot invert the nozzle ordering.
        batches.sort{$0.z==$1.z ? $0.index<$1.index:$0.z<$1.z}
        for batch in batches{
            ordered.removeAll(keepingCapacity:true)
            if batch.asset == -2{
                let mv=batch.matrix,localEye=simd_inverse(mv).columns.3
                let axis=mv*SIMD4(bossRows[20],bossRows[21],bossRows[22],0)
                let eyeAxis=simd_normalize(SIMD3(axis.x,axis.y,axis.z))
                // All supported B82 boss exhaust axes are parallel by construction.
                for i in 0..<((bossRows.count-16)/16){
                    let a=16+i*16,r=bossRows
                    let root=SIMD3(r[a],r[a+1],r[a+2]),radius=r[a+7]*1.62
                    let world=mv*SIMD4(root.x,root.y,root.z,1),point=SIMD3(world.x,world.y,world.z)
                    let section=point-eyeAxis*simd_dot(point,eyeAxis),key = -simd_dot(section,section)
                    let jet=Jet(mv:mv,rootLength:SIMD4(root.x,root.y,root.z,r[a+3]),
                        axisRadius:SIMD4(r[a+4],r[a+5],r[a+6],radius),
                        basisAperture:SIMD4(r[a+8],r[a+9],r[a+10],r[a+7]/radius),
                        eyePhase:SIMD4(localEye.x,localEye.y,localEye.z,r[a+14]),
                        style:SIMD4(r[a+12],r[a+13],r[a+11],0))
                    ordered.append(OrderedJet(jet:jet,key:key,index:i))
                }
                ordered.sort{$0.key==$1.key ? $0.index<$1.index:$0.key<$1.key}
                for jet in ordered{jets.append(jet.jet)}
                continue
            }
            if batch.asset <= -3-relayJets.count{
                let i=(-3-relayJets.count-batch.asset)*3,r=crabRows
                let mv=batch.matrix,localEye=simd_inverse(mv).columns.3
                let radius:Float=0.86*1.62
                let seed=Int(r[i+1]),phase=Float((seed%32+32)%32)/32
                jets.append(Jet(mv:mv,rootLength:SIMD4(0,-9.92,0,r[i]),
                    axisRadius:SIMD4(0,-1,0,radius),basisAperture:SIMD4(0,0,1,0.86/radius),
                    eyePhase:SIMD4(localEye.x,localEye.y,localEye.z,phase),style:SIMD4(0,1,r[i+2],0)))
                continue
            }
            if batch.asset <= -3{
                let r=relayJets[-3-batch.asset],mv=batch.matrix,localEye=simd_inverse(mv).columns.3
                let axis=mv*SIMD4<Float>(0,-1,0,0),eyeAxis=simd_normalize(SIMD3(axis.x,axis.y,axis.z))
                for i in 0..<4{
                    let root=SIMD3<Float>(i<2 ? -0.52:0.52,0.009,(i&1)==0 ? -0.52:0.52)
                    let radius:Float=0.105*1.62,world=mv*SIMD4(root.x,root.y,root.z,1),point=SIMD3(world.x,world.y,world.z)
                    let section=point-eyeAxis*simd_dot(point,eyeAxis),key = -simd_dot(section,section)
                    let jet=Jet(mv:mv,rootLength:SIMD4(root.x,root.y,root.z,r.length),
                        axisRadius:SIMD4(0,-1,0,radius),basisAperture:SIMD4(0,0,1,0.105/radius),
                        eyePhase:SIMD4(localEye.x,localEye.y,localEye.z,Float(i)/32),
                        style:SIMD4(1,r.strength,r.clock,0))
                    ordered.append(OrderedJet(jet:jet,key:key,index:i))
                }
                ordered.sort{$0.key==$1.key ? $0.index<$1.index:$0.key<$1.key}
                for jet in ordered{jets.append(jet.jet)}
                continue
            }
            let isCargo=batch.asset == -1
            appendShipJets(matrix:batch.matrix,isCargo:isCargo,nozzles:isCargo ? cargoNozzles:(NP1160EngineFits.source[batch.asset] ?? []),frame:frame)

        }
    }
    private func appendShipJets(matrix:simd_float4x4,isCargo:Bool,nozzles:[NP1160EngineFits.Nozzle],frame:NPRenderFrame){
        ordered.removeAll(keepingCapacity:true)
            let axis:SIMD3<Float>=isCargo ? SIMD3(-1,0,0):SIMD3(0,-1,0),u=isCargo ? SIMD3<Float>(0,1,0):SIMD3<Float>(0,0,1)
            let mv=matrix,localEye=simd_inverse(mv).columns.3
            let a=mv*SIMD4(axis.x,axis.y,axis.z,0),eyeAxis=simd_normalize(SIMD3(a.x,a.y,a.z))
            for (i,nozzle) in nozzles.enumerated(){
                let length=isCargo ? NP1160EngineFits.cargoLength(clock:frame.clock,index:i,mission:frame.level):NP1160EngineFits.length(nozzle,clock:frame.clock,index:i)
                let radius=nozzle.aperture*1.62,root=nozzle.root
                let world=mv*SIMD4(root.x,root.y,root.z,1)
                let point=SIMD3(world.x,world.y,world.z)
                let section=point-eyeAxis*simd_dot(point,eyeAxis),key = -simd_dot(section,section)
                let jet=Jet(mv:mv,rootLength:SIMD4(root.x,root.y,root.z,length),
                    axisRadius:SIMD4(axis.x,axis.y,axis.z,radius),
                    basisAperture:SIMD4(u.x,u.y,u.z,nozzle.aperture/radius),
                    eyePhase:SIMD4(localEye.x,localEye.y,localEye.z,Float(i%32)/32),
                    style:SIMD4(0,isCargo ? 1:0.92,frame.clock,0))
                ordered.append(OrderedJet(jet:jet,key:key,index:i))
            }
            ordered.sort{$0.key==$1.key ? $0.index<$1.index:$0.key<$1.key}
            for jet in ordered{jets.append(jet.jet)}
    }
    func prepareFilmCargo(frame:NPRenderFrame,matrices:NP1160FrameMatrices,model:simd_float4x4?,traffic:NP1160NativeTraffic,arena:CarbonisFXStreamingBuffers568)throws{
        packed.removeAll(keepingCapacity:true);ranges.removeAll(keepingCapacity:true);jets.removeAll(keepingCapacity:true);buffer=nil
        guard let model else{return}
        appendShipJets(matrix:matrices.view*model,isCargo:true,nozzles:NP1160EngineFits.cargo(sockets:traffic.sockets,canonical:traffic.canonical),frame:frame)
        packed.append(contentsOf:jets);ranges[-1]=0..<packed.count
        if !packed.isEmpty{guard let stream=arena.upload(packed,as:.engineInstances)else{throw Failure.metal};buffer=stream}
    }
    func prepare(frame:NPRenderFrame,matrices:NP1160FrameMatrices,actors:UnsafeBufferPointer<NPRenderActor>,
                 arena:CarbonisFXStreamingBuffers568,cargoModel:simd_float4x4?,traffic:NP1160NativeTraffic?,
                 core:NP1160NativeSession,relayJets:[RelayJet],plans:[NP1160MirrorPlanarMetal.ViewPlan])throws{
        packed.removeAll(keepingCapacity:true);ranges.removeAll(keepingCapacity:true);buffer=nil
        try build(frame:frame,matrices:matrices,actors:actors,cargoModel:cargoModel,traffic:traffic,core:core,relayJets:relayJets,pane:nil)
        packed.append(contentsOf:jets);ranges[-1]=0..<packed.count
        if !packed.isEmpty{
            for pane in plans{
                let first=packed.count
                try build(frame:frame,matrices:pane.matrices,actors:actors,cargoModel:cargoModel,traffic:traffic,core:core,relayJets:relayJets,pane:pane)
                packed.append(contentsOf:jets)
                if first<packed.count{ranges[pane.id]=first..<packed.count}
            }
        }
        if !packed.isEmpty{guard let stream=arena.upload(packed,as:.engineInstances) else{throw Failure.metal};buffer=stream}
    }
    @discardableResult
    func encode(_ e:MTLRenderCommandEncoder,matrices:NP1160FrameMatrices,pane:Int = -1,
                reflectedDepth:MTLDepthStencilState?=nil)->Int{
        guard let buffer,let range=ranges[pane],!range.isEmpty else{return 0}
        var projection=matrices.projection
        if let reflectedDepth,let reflectedPipeline{
            e.npSetRenderPipelineState(reflectedPipeline);e.setDepthStencilState(reflectedDepth)
        }else{e.npSetRenderPipelineState(pipeline);e.setDepthStencilState(depth)}
        e.setCullMode(.none)
        let offset=range.lowerBound*MemoryLayout<Jet>.stride
        e.setVertexBuffer(buffer,offset:offset,index:0)
        e.setFragmentBuffer(buffer,offset:offset,index:0)
        e.setVertexBytes(&projection,length:64,index:1);e.setFragmentBytes(&projection,length:64,index:1)
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:36,instanceCount:range.count)
        return range.count
    }
}
#endif

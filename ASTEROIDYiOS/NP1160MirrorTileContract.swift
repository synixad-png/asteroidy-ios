#if NP1160_NATIVE_CORE && targetEnvironment(simulator)
import Foundation
import MetalKit
import simd
import OSLog

/// GPU contract: real overlapping stencil panes, original separate clear
/// versus new in-encoder depth reset. Only compiled for the simulator.
enum NP1160MirrorTileContract{
    enum Failure:Error{case metal,pixelMismatch,empty}
    static func verify(device:MTLDevice,library:MTLLibrary,maskPipeline:MTLRenderPipelineState,
                       maskDepth:MTLDepthStencilState,reflectedDepth:MTLDepthStencilState,tileDepth:NP1160MirrorTileDepth)throws{
        let d=MTLRenderPipelineDescriptor()
        d.vertexFunction=library.makeFunction(name:"np1160MirrorMaskVertex");d.fragmentFunction=library.makeFunction(name:"np1160MirrorMaskFragment")
        d.colorAttachments[0].pixelFormat = .bgra8Unorm;d.depthAttachmentPixelFormat = .depth32Float_stencil8;d.stencilAttachmentPixelFormat = .depth32Float_stencil8
        let colorPipeline=try device.makeRenderPipelineState(descriptor:d)
        guard let queue=device.makeCommandQueue()else{throw Failure.metal}
        func rectangle(_ x0:Float,_ x1:Float,_ y0:Float,_ y1:Float,_ z:Float)throws->MTLBuffer{
            let points:[Float]=[x0,y0,z,x1,y0,z,x1,y1,z,x0,y0,z,x1,y1,z,x0,y1,z]
            guard let b=points.withUnsafeBytes({raw in raw.baseAddress.flatMap{device.makeBuffer(bytes:$0,length:raw.count,options:[])}})else{throw Failure.metal}
            return b
        }
        let left=try rectangle(-0.9,0.35,-0.8,0.8,0.2),right=try rectangle(-0.35,0.9,-0.8,0.8,0.6)
        let reflectedLeft=try rectangle(-0.85,0.4,-0.6,0.6,0.7)
        let reflectedRight=try rectangle(0.1,0.8,-0.4,0.8,0.8)
        func run(width:Int,height:Int,combined:Bool)throws->Data{
            let cd=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.bgra8Unorm,width:width,height:height,mipmapped:false);cd.storageMode = .private;cd.usage=[.renderTarget]
            let dd=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.depth32Float_stencil8,width:width,height:height,mipmapped:false);dd.storageMode = .private;dd.usage=[.renderTarget]
            guard let color=device.makeTexture(descriptor:cd),let depth=device.makeTexture(descriptor:dd),
                  let command=queue.makeCommandBuffer(),let buffer=device.makeBuffer(length:width*height*4,options:.storageModeShared)else{throw Failure.metal}
            func pass(first:Bool)throws->MTLRenderCommandEncoder{
                let p=MTLRenderPassDescriptor()
                p.colorAttachments[0].texture=color;p.colorAttachments[0].loadAction=first ? .clear:.load
                p.colorAttachments[0].clearColor=MTLClearColor(red:1,green:0,blue:0,alpha:1);p.colorAttachments[0].storeAction = .store
                p.depthAttachment.texture=depth;p.depthAttachment.loadAction = .clear;p.depthAttachment.clearDepth=1;p.depthAttachment.storeAction = .dontCare
                p.stencilAttachment.texture=depth;p.stencilAttachment.loadAction=first ? .clear:.load;p.stencilAttachment.clearStencil=0
                p.stencilAttachment.storeAction=first && !combined ? .store:.dontCare
                guard let e=command.makeRenderCommandEncoder(descriptor:p)else{throw Failure.metal}
                return e
            }
            func draw(_ e:MTLRenderCommandEncoder,_ pipeline:MTLRenderPipelineState,_ state:MTLDepthStencilState,_ b:MTLBuffer,_ ref:UInt32){
                var vp=matrix_identity_float4x4,scale:Float=1
                e.setRenderPipelineState(pipeline);e.setDepthStencilState(state);e.setCullMode(.none)
                e.setVertexBuffer(b,offset:0,index:0);e.setVertexBytes(&vp,length:64,index:1);e.setVertexBytes(&scale,length:4,index:2)
                e.setStencilReferenceValue(ref);e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:6)
            }
            let mark=try pass(first:true)
            draw(mark,maskPipeline,maskDepth,left,1);draw(mark,maskPipeline,maskDepth,right,2)
            let reflection:MTLRenderCommandEncoder
            if combined{tileDepth.reset(mark,width:width,height:height);reflection=mark}
            else{mark.endEncoding();reflection=try pass(first:false)}
            draw(reflection,colorPipeline,reflectedDepth,reflectedLeft,1);draw(reflection,colorPipeline,reflectedDepth,reflectedRight,2)
            reflection.endEncoding()
            guard let blit=command.makeBlitCommandEncoder()else{throw Failure.metal}
            blit.copy(from:color,sourceSlice:0,sourceLevel:0,sourceOrigin:MTLOrigin(x:0,y:0,z:0),
                sourceSize:MTLSize(width:width,height:height,depth:1),to:buffer,destinationOffset:0,
                destinationBytesPerRow:width*4,destinationBytesPerImage:width*height*4)
            blit.endEncoding();command.commit();command.waitUntilCompleted()
            guard command.status == .completed else{throw Failure.metal}
            return Data(bytes:buffer.contents(),count:width*height*4)
        }
        var pixels=0
        for (w,h) in [(64,64),(128,64)]{
            let reference=try run(width:w,height:h,combined:false),candidate=try run(width:w,height:h,combined:true)
            guard reference==candidate else{throw Failure.pixelMismatch}
            let clear=reference.withUnsafeBytes{(raw:UnsafeRawBufferPointer) -> Int in stride(from:0,to:raw.count,by:4).filter{raw[$0+2]==255}.count}
            guard clear>100,w*h-clear>100 else{throw Failure.empty}
            pixels+=w*h
        }
        Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_MIRROR_TILE_EXACT pixels=\(pixels,privacy:.public)")
    }
}
#endif

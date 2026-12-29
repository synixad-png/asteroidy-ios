import MetalKit

/// One sample-variant owner. The normal pipeline remains untouched; 2x is
/// compiled before a frame and used only on explicitly registered world encoders.
/// Offscreen reflections/shadows/filters continue to use their original sample count.
enum NP1160MSAA2 {
    enum Failure:Error{case metal,thread,missingVariant}
    private static let lock=NSLock()
    private static let variants=NSMapTable<AnyObject,AnyObject>(keyOptions:[.weakMemory,.objectPointerPersonality],valueOptions:.strongMemory)
    private static var unavailable=Set<ObjectIdentifier>()
    // Native world encoders run on the main thread (CampaignMetalHost).
    private static var active:ObjectIdentifier?
    private static var abortPipeline:MTLRenderPipelineState?
    private static var activeDevice:ObjectIdentifier?
    private static var failed=false
    static func supported(_ device:MTLDevice)->Bool{
        lock.lock();defer{lock.unlock()};return device.supportsTextureSampleCount(2) && !unavailable.contains(ObjectIdentifier(device))
    }
    static func disable(_ device:MTLDevice){lock.lock();unavailable.insert(ObjectIdentifier(device));lock.unlock()}
    static func make(_ device:MTLDevice,_ descriptor:MTLRenderPipelineDescriptor)throws->MTLRenderPipelineState{
        let single=try device.makeRenderPipelineState(descriptor:descriptor)
        guard descriptor.rasterSampleCount==1,descriptor.depthAttachmentPixelFormat == .depth32Float,descriptor.colorAttachments[0].pixelFormat != .invalid,supported(device) else{return single}
        do{
            guard let copy=descriptor.copy() as? MTLRenderPipelineDescriptor else{throw Failure.metal}
            copy.rasterSampleCount=2
            let multi=try device.makeRenderPipelineState(descriptor:copy)
            lock.lock();variants.setObject(multi,forKey:single);lock.unlock()
        }catch{
            // Fail closed to the original single-sample route on the whole
            // device; never pair a one-sample pipeline with a two-sample encoder.
            disable(device)
            NSLog("NP1160: hardware MSAA2 unavailable: %@",String(describing:error))
        }
        return single
    }
    static func enter(_ encoder:MTLRenderCommandEncoder,enabled:Bool,abort:MTLRenderPipelineState?,device:MTLDevice)throws{
        guard enabled else{exit();return}
        guard Thread.isMainThread,let abort else{throw Failure.thread}
        failed=false;active=ObjectIdentifier(encoder);abortPipeline=abort;activeDevice=ObjectIdentifier(device)
    }
    static func exit(){if Thread.isMainThread{active=nil;abortPipeline=nil;activeDevice=nil}}
    static func check()throws{if Thread.isMainThread,failed{failed=false;throw Failure.missingVariant}}
    static func bind(_ encoder:MTLRenderCommandEncoder,_ original:MTLRenderPipelineState){
        if Thread.isMainThread,active==ObjectIdentifier(encoder){
            lock.lock();let p=variants.object(forKey:original) as? MTLRenderPipelineState;lock.unlock()
            // All draws in this frame will be discarded by the command owner
            // if a new unregistered pipeline violates the sample-count contract.
            if let p{encoder.setRenderPipelineState(p);return}
            if let abortPipeline{
                failed=true
                if let activeDevice{lock.lock();unavailable.insert(activeDevice);lock.unlock()}
                NSLog("NP1160: aborting frame; missing 2x variant for %@",original.label ?? "pipeline")
                encoder.setRenderPipelineState(abortPipeline);return
            }
        }
        encoder.setRenderPipelineState(original)
    }
}
extension MTLDevice{
    func npMakeRenderPipelineState(descriptor:MTLRenderPipelineDescriptor)throws->MTLRenderPipelineState{try NP1160MSAA2.make(self,descriptor)}
}
extension MTLRenderCommandEncoder{
    func npSetRenderPipelineState(_ p:MTLRenderPipelineState){NP1160MSAA2.bind(self,p)}
}
/// Apple tile memory is resolved to the original scene/color/depth textures.
/// The second-stage effects sample single-sample depth, just like PC v222.
final class NP1160MultisampleTargets {
    private var color,depth:MTLTexture?
    private let device:MTLDevice
    private let abort8,abort16:MTLRenderPipelineState?
    private(set) var abort:MTLRenderPipelineState?
    init(device:MTLDevice)throws{
        self.device=device
        if NP1160MSAA2.supported(device){
            let library=try device.makeDefaultLibrary(bundle:.main)
            func pipeline(_ format:MTLPixelFormat)throws->MTLRenderPipelineState{
                let d=MTLRenderPipelineDescriptor();d.vertexFunction=library.makeFunction(name:"np1160MSAAAbortVertex");d.fragmentFunction=library.makeFunction(name:"np1160MSAAAbortFragment");d.colorAttachments[0].pixelFormat=format;d.depthAttachmentPixelFormat = .depth32Float;d.rasterSampleCount=2
                return try device.makeRenderPipelineState(descriptor:d)
            }
            do{let a=try pipeline(.bgra8Unorm),b=try pipeline(.rgba16Float);abort8=a;abort16=b}
            catch{NP1160MSAA2.disable(device);abort8=nil;abort16=nil;NSLog("NP1160: MSAA2 abort pipeline unavailable: %@",String(describing:error))}
        }else{abort8=nil;abort16=nil}
    }
    func configure(_ pass:MTLRenderPassDescriptor,requested:Bool)throws->Bool{
        guard requested,Thread.isMainThread,NP1160MSAA2.supported(device),let sc=pass.colorAttachments[0].texture,let sd=pass.depthAttachment.texture,sc.sampleCount==1,sd.sampleCount==1,pass.colorAttachments[0].loadAction == .clear,pass.depthAttachment.loadAction == .clear else{return false}
        abort=sc.pixelFormat == .rgba16Float ? abort16:abort8
        guard abort != nil else{return false}
        let keepDepth=pass.depthAttachment.storeAction == .store
        guard !keepDepth || sd.storageMode != .memoryless else{return false}
        if color?.width != sc.width || color?.height != sc.height || color?.pixelFormat != sc.pixelFormat || depth?.pixelFormat != sd.pixelFormat{
            func texture(_ source:MTLTexture)throws->MTLTexture{
                let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:source.pixelFormat,width:source.width,height:source.height,mipmapped:false);d.textureType = .type2DMultisample;d.sampleCount=2;d.storageMode = .memoryless;d.usage=[.renderTarget]
                guard let t=device.makeTexture(descriptor:d)else{throw NP1160MSAA2.Failure.metal};return t
            }
            do{let c=try texture(sc),d=try texture(sd);color=c;depth=d}
            catch{NP1160MSAA2.disable(device);NSLog("NP1160: MSAA2 attachment unavailable: %@",String(describing:error));return false}
        }
        pass.colorAttachments[0].texture=color;pass.colorAttachments[0].resolveTexture=sc;pass.colorAttachments[0].storeAction = .multisampleResolve
        pass.depthAttachment.texture=depth
        if keepDepth{pass.depthAttachment.resolveTexture=sd;pass.depthAttachment.depthResolveFilter = .sample0;pass.depthAttachment.storeAction = .multisampleResolve}
        else{pass.depthAttachment.resolveTexture=nil;pass.depthAttachment.storeAction = .dontCare}
        return true
    }
}

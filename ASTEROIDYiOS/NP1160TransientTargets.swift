#if NP1160_NATIVE_CORE
import MetalKit

/// Transient attachments with clear + discard/resolve never need backing
/// memory on Apple tile GPUs. Simulator keeps private storage.
enum NP1160TransientTargets{
    static var storage:MTLStorageMode{
        #if targetEnvironment(simulator)
        return .private
        #else
        return .memoryless
        #endif
    }
}
#endif

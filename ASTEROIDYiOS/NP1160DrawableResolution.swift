#if NP1160_NATIVE_CORE
import Foundation

/// Source desktop 16:9 width choices, adapted to actual landscape device
/// ratio. Native option for full iPhone/iPad pixels; no upscaling beyond
/// display, no stretching or change to physics/HUD logical dimensions.
enum NP1160DrawableResolution {
    static let sourceWidths=[960,1280,1600,1920,2560]
    static func pixels(width:Double,height:Double,scale:Double,choice:Int)->(Int,Int){
        guard width.isFinite,height.isFinite,scale.isFinite,width>0,height>0,scale>0 else{return (0,0)}
        let nativeW=max(1,Int((width*scale).rounded())),nativeH=max(1,Int((height*scale).rounded()))
        guard sourceWidths.indices.contains(choice) else{return (nativeW,nativeH)}
        let ratio=min(1,Double(sourceWidths[choice])/Double(max(nativeW,nativeH)))
        return (max(1,Int((Double(nativeW)*ratio).rounded())),max(1,Int((Double(nativeH)*ratio).rounded())))
    }
}
#endif

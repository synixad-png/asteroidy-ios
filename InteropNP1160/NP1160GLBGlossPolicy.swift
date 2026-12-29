import Foundation
/// H55Scene.SetMaterial source: make the eligibility decision once from the
/// actual GLB material and pass the live option47 fraction per visible draw.
enum NP1160GLBGlossPolicy{
    static func eligible(source:NP1160NativeAssets.Source,blended:Bool,emission:Float)->Bool{
        // All these assets use the source's planetMode463=true; tagged
        // HangarLab glass (planetMode463=false) belongs to a different owner.
        !(source == .eclipseRocks || source == .ferrofluidRocks || source == .newHomeRocks || source == .walker629 || blended || emission > 0.25)
    }
}

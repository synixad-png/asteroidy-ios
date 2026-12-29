import Foundation
/// One previous presented orbital view and physical portal seat. The linked
/// tunnel must not mutate either; the transit effect uses the retained orbital
/// camera just as ApplyPortalTransit897 uses sphereEye67 and introView.
struct NP1160PortalFlightHistory{
    private(set) var camera:[Float]?
    private(set) var seat:[Float]?
    private(set) var linked=false
    private static let zero=Array(repeating:Float(0),count:24)
    func inputs(current:[Float],normalCamera:[Float])->(portal:[Float],previous:[Float],camera:[Float]){
        let p=current.count==24 ? current:Self.zero
        return(p,seat ?? Self.zero,camera ?? normalCamera)
    }
    mutating func commitOrbital(camera:[Float],portal:[Float]){
        precondition(camera.count==12)
        self.camera=camera;seat=portal.count==24 ? portal:nil;linked=false
    }
    mutating func cross(){linked=true}
    func transitRows(current:[Float])->[Float]{
        guard linked,let seat,current.count==24 else{return []}
        // Frozen frame/shaft/floor/style, live age/formation/clock/gates.
        var out=seat
        for i in [11,15,18,19,20,21,22,23]{out[i]=current[i]}
        return out
    }
}

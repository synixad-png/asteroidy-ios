#if NP1160_NATIVE_CORE
import simd
import NP1160Core

/// Native frame matrices come from NP1160. The only mobile-side optical
/// adaptation is the already approved viewport fitting and Metal's depth
/// range [0,1] in place of OpenGL [-1,1].
struct NP1160FrameMatrices {
    let view,projection,pilot:simd_float4x4
    var near:Float{projection.columns.3.z/projection.columns.2.z}
    init(view:simd_float4x4,projection:simd_float4x4,pilot:simd_float4x4){
        self.view=view;self.projection=projection;self.pilot=pilot
    }
    /// The second pilot is a native snapshot, never a second Swift simulation.
    func forSecondPilot(_ frame:NPRenderFrame)->NP1160FrameMatrices{
        let pose=simd_float4x4(columns:(
            SIMD4(frame.pilot_two0,frame.pilot_two1,frame.pilot_two2,frame.pilot_two3),
            SIMD4(frame.pilot_two4,frame.pilot_two5,frame.pilot_two6,frame.pilot_two7),
            SIMD4(frame.pilot_two8,frame.pilot_two9,frame.pilot_two10,frame.pilot_two11),
            SIMD4(frame.pilot_two12,frame.pilot_two13,frame.pilot_two14,frame.pilot_two15)))
        return .init(view:view,projection:projection,pilot:pose)
    }
    static func secondPilotFrame(_ frame:NPRenderFrame)->NPRenderFrame{
        var f=frame
        f.pilot_visible=frame.pilot_two_visible
        f.pilot_flame_power=frame.pilot_two_flame_power
        return f
    }
    static func projection(lens:SIMD2<Float>,near:Float,far:Float)->simd_float4x4{
        simd_float4x4(columns:(SIMD4(lens.x,0,0,0),SIMD4(0,lens.y,0,0),
            SIMD4(0,0,far/(near-far),-1),SIMD4(0,0,near*far/(near-far),0)))
    }
    static func adaptedLens(_ source:SIMD2<Float>,aspect:Float)->SIMD2<Float>{
        NP1160PortalFlightFrame.adaptedLens(source,aspect:aspect)
    }
    var cameraRows:[Float]{
        let eye=simd_inverse(view).columns.3,c0=view.columns.0,c1=view.columns.1,c2=view.columns.2
        return [eye.x,eye.y,eye.z,c0.x,c1.x,c2.x,c0.y,c1.y,c2.y,-c0.z,-c1.z,-c2.z]
    }
    init(flight:NP1160PortalFlightFrame,aspect:Float){
        let v=flight.sourceOrbitView,p=flight.orbitalHull.hullColumns(scale:flight.scale)
        view=simd_float4x4(columns:(v[0],v[1],v[2],v[3]))
        pilot=simd_float4x4(columns:(p[0],p[1],p[2],p[3]))
        projection=Self.projection(lens:Self.adaptedLens(flight.orbitCamera.lens,aspect:aspect),near:flight.near,far:1600)
    }
    func applyingOrbitView(to source:NPRenderFrame,flight:NP1160PortalFlightFrame)->NPRenderFrame{
        var f=source;let a=view.columns
        f.view0=a.0.x;f.view1=a.0.y;f.view2=a.0.z;f.view3=a.0.w
        f.view4=a.1.x;f.view5=a.1.y;f.view6=a.1.z;f.view7=a.1.w
        f.view8=a.2.x;f.view9=a.2.y;f.view10=a.2.z;f.view11=a.2.w
        f.view12=a.3.x;f.view13=a.3.y;f.view14=a.3.z;f.view15=a.3.w
        f.eye_radius=simd_length(flight.orbitCamera.eye);f.camera_flags=16
        // Raw pilot columns stay the actual gameplay pilot for fog and FX;
        // the cinematic hull consumes only this frame's supplied matrices.
        f.pilot_visible=flight.showOrbitalHull ? 1:0
        return f
    }
    init(_ frame:NPRenderFrame,aspect:Float){
        view=simd_float4x4(columns:(
            SIMD4(frame.view0,frame.view1,frame.view2,frame.view3),
            SIMD4(frame.view4,frame.view5,frame.view6,frame.view7),
            SIMD4(frame.view8,frame.view9,frame.view10,frame.view11),
            SIMD4(frame.view12,frame.view13,frame.view14,frame.view15)))
        pilot=simd_float4x4(columns:(
            SIMD4(frame.pilot0,frame.pilot1,frame.pilot2,frame.pilot3),
            SIMD4(frame.pilot4,frame.pilot5,frame.pilot6,frame.pilot7),
            SIMD4(frame.pilot8,frame.pilot9,frame.pilot10,frame.pilot11),
            SIMD4(frame.pilot12,frame.pilot13,frame.pilot14,frame.pilot15)))
        let near:Float=0.4,far:Float=1600
        let fit=MissionViewportFraming568.focals(aspect:aspect,sourceVerticalFocal:2)
        projection=Self.projection(lens:SIMD2(fit.horizontal,fit.vertical),near:near,far:far)
    }
}
#endif

import Foundation
import NP1160Core

/// Replaces the old per-frame Swift simulation when the native route is active.
/// Only this object consumes real time. Rendering consumes interpolated
/// snapshots; it never drives the original physics a second time.
final class NP1160FrameDriver {
    let core:NP1160NativeSession
    private var previous:TimeInterval?
    private var accumulator:Double=0
    static let step=1.0/120.0
    init(core:NP1160NativeSession){self.core=core}
    func resetClock(){previous=nil;accumulator=0}
    func frame<R>(at now:TimeInterval,primary rawPrimary:NPFrameInput,
                  secondary:NPFrameInput=NPFrameInput(),uiBlocked:Bool=false,
                  _ render:(NPRenderFrame,UnsafeBufferPointer<NPRenderActor>)throws->R)throws->R {
        let wall=previous.map{max(0,min(0.1,now-$0))} ?? 0
        previous=now
        var primary=rawPrimary
        let scale=try core.prepareFrame(wallSeconds:Float(wall),uiBlocked:uiBlocked,input:&primary)
        accumulator+=wall*Double(scale)
        while accumulator+1e-10>=Self.step{
            try core.tick(primary:primary,secondary:secondary)
            accumulator=max(0,accumulator-Self.step)
        }
        let phase:Float=uiBlocked ? 1 : Float(max(0,min(1,accumulator*120)))
        return try core.withPresentation(phase:phase,render)
    }
}

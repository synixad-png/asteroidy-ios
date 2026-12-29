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
    func resetClock(){previous=nil;accumulator=0;phase=1}
    private(set) var phase:Float=1
    /// The caller is the sole clock owner (display or campaign host). Views
    /// with their own metal draw loop use present(), never advance() again.
    @discardableResult
    func advance(at now:TimeInterval,primary rawPrimary:NPFrameInput,
                 secondary:NPFrameInput=NPFrameInput(),uiBlocked:Bool=false,
                 stopAfterTick:(()throws->Bool)?=nil)throws->Int{
        let wall=previous.map{max(0,min(0.1,now-$0))} ?? 0
        previous=now
        var primary=rawPrimary
        let scale=try core.prepareFrame(wallSeconds:Float(wall),uiBlocked:uiBlocked,input:&primary)
        accumulator+=wall*Double(scale)
        var ticks=0
        while accumulator+1e-10>=Self.step{
            try core.tick(primary:primary,secondary:secondary)
            accumulator=max(0,accumulator-Self.step);ticks+=1
            if try stopAfterTick?() == true{accumulator=0;break}
        }
        phase=uiBlocked ? 1 : Float(max(0,min(1,accumulator*120)))
        return ticks
    }
    func present<R>(_ render:(NPRenderFrame,UnsafeBufferPointer<NPRenderActor>)throws->R)throws->R{
        try core.withPresentation(phase:phase,render)
    }
    func frame<R>(at now:TimeInterval,primary rawPrimary:NPFrameInput,
                  secondary:NPFrameInput=NPFrameInput(),uiBlocked:Bool=false,
                  _ render:(NPRenderFrame,UnsafeBufferPointer<NPRenderActor>)throws->R)throws->R {
        try advance(at:now,primary:rawPrimary,secondary:secondary,uiBlocked:uiBlocked)
        return try present(render)
    }
}

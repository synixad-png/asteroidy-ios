import Foundation
import NP1160Core

/// Scoped native geometry owner: one mission's real source arrays, released
/// once copied to Metal. Route samples remain small and owned by C#.
final class NP1160NativeTrophy{
    enum Failure:Error{case open,invalid,data}
    private let handle:UnsafeMutableRawPointer
    let info:[Int32]
    let basis:[Float],entrance:[Float]
    private var frame=[Float](repeating:0,count:38)
    private var portal=[Float](repeating:0,count:24),camera=[Float](repeating:0,count:12)
    init(style:Int32)throws{
        guard let h=np_trophy_open(style)else{throw Failure.open}
        handle=h
        do{
            var a=[Int32](repeating:0,count:32)
            let n=a.withUnsafeMutableBufferPointer{np_trophy_info(h,$0.baseAddress,Int32($0.count))}
            guard n>=14,n<=32,a[0]==style,a[1]>=1,a[1]<=4,n==8+a[1]*6,a[7]==38 else{throw Failure.invalid}
            info=Array(a.prefix(Int(n)))
            func read(_ attr:Int32,_ count:Int)throws->[Float]{
                var ptr:UnsafeRawPointer?,length:Int32=0
                guard let lease=np_trophy_data(h,-1,attr,&ptr,&length)else{throw Failure.data}
                defer{np_asset_close(lease)}
                guard let ptr,length==count*4 else{throw Failure.invalid}
                return Array(UnsafeBufferPointer(start:ptr.assumingMemoryBound(to:Float.self),count:count))
            }
            basis=try read(0,15);entrance=try read(2,12)
        }catch{np_trophy_close(h);throw error}
    }
    deinit{np_trophy_close(handle)}
    func withData<R>(part:Int32,attr:Int32,_ body:(UnsafeRawBufferPointer)throws->R)throws->R?{
        var ptr:UnsafeRawPointer?,length:Int32=0
        guard let lease=np_trophy_data(handle,part,attr,&ptr,&length)else{
            if length<0{throw Failure.data};return nil
        }
        defer{np_asset_close(lease)}
        guard let ptr,length>0 else{throw Failure.invalid}
        return try body(UnsafeRawBufferPointer(start:ptr,count:Int(length)))
    }
    private var flightRows=[Float](repeating:0,count:104)
    func flight(core:NP1160NativeSession,portal:[Float],previous:[Float],camera:[Float],aspect:Float,planetScale:Float=1,shipScale:Float=1)throws->[Float]?{
        let n=try core.trophyFlight(handle,portal:portal,previous:previous,camera:camera,aspect:aspect,planetScale:planetScale,shipScale:shipScale,into:&flightRows)
        return n==0 ? nil:flightRows
    }
    private var sequenceRows=[Float](repeating:0,count:12468)
    func sequence(core:NP1160NativeSession,approachStarted:Bool)throws->[Float]?{
        let n=try core.trophySequence(handle,approachStarted:approachStarted,into:&sequenceRows)
        return n==0 ? nil:Array(sequenceRows.prefix(n))
    }
    private var bossRows=[Float](repeating:0,count:4172)
    func boss(core:NP1160NativeSession)throws->[Float]?{
        let n=try core.trophyBossFrame(handle,into:&bossRows)
        return n==0 ? nil:Array(bossRows.prefix(n))
    }
    func releaseMeshes(){np_trophy_release_meshes(handle)}
    func sample(time:Float)throws->[Float]{
        let n=frame.withUnsafeMutableBufferPointer{np_trophy_sample(handle,time,$0.baseAddress,Int32($0.count))}
        guard n==38,frame.allSatisfy({$0.isFinite})else{throw Failure.invalid}
        return frame
    }
    func linked(_ portalRows:[Float],_ cameraRows:[Float])throws->[Float]{
        guard portalRows.count==24,cameraRows.count==12 else{throw Failure.invalid}
        portal.replaceSubrange(0..<24,with:portalRows);camera.replaceSubrange(0..<12,with:cameraRows)
        let n=portal.withUnsafeBufferPointer{p in camera.withUnsafeBufferPointer{c in frame.withUnsafeMutableBufferPointer{r in
            np_trophy_linked(handle,p.baseAddress,c.baseAddress,r.baseAddress,Int32(r.count))
        }}}
        guard n==38,frame.allSatisfy({$0.isFinite})else{throw Failure.invalid}
        return frame
    }
}

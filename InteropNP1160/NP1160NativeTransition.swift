import NP1160Core
/// The original v909 tunnel source routes and vertex streams; not the old
/// iOS tunnel. Consume each chunk before advancing; GPU owns its uploaded data.
final class NP1160NativeTransition {
    enum Failure:Error{case source(Int32),malformed}
    let handle:UnsafeMutableRawPointer
    let style:Int32
    private var info=[Int32](repeating:0,count:5)
    private var frameRows=[Float](repeating:0,count:16384)
    private(set) var finished=false
    struct Chunk{
        let count,vertices,width,indexBytes:Int
        let points:Bool
        let bounds:[Double]
    }
    init(style:Int32)throws{
        guard (0...5).contains(style),let h=np_transition_open(style)else{throw Failure.source(-1)}
        handle=h;self.style=style
    }
    deinit{np_transition_close(handle)}
    func next()throws->Chunk?{
        if finished{return nil}
        let n=info.withUnsafeMutableBufferPointer{np_transition_next(handle,$0.baseAddress,5)}
        guard n==0||n==1 else{throw Failure.source(n)}
        if n==0{finished=true;return nil}
        let count=Int(info[0]),vertices=Int(info[1]),width=Int(info[2]),points=info[3]==1,index=Int(info[4])
        guard count>0,vertices>0,vertices<=count,[9,11,13,14].contains(width),[0,2,4].contains(index),
              info[3]==0||info[3]==1,(!points ? count%3==0:index==0),index != 0 || count==vertices else{throw Failure.malformed}
        guard let bounds=try withData(2,{r -> [Double] in
            guard r.count==48 else{throw Failure.malformed}
            let a=Array(r.bindMemory(to:Double.self))
            guard a.allSatisfy({$0.isFinite}),a[3]>=0,a[4]>=0,a[5]>=0 else{throw Failure.malformed};return a
        })else{throw Failure.malformed}
        return Chunk(count:count,vertices:vertices,width:width,indexBytes:index,points:points,bounds:bounds)
    }
    func withData<R>(_ attr:Int32,_ body:(UnsafeRawBufferPointer)throws->R)throws->R?{
        var ptr:UnsafeRawPointer?,length:Int32=0
        guard let lease=np_transition_data(handle,attr,&ptr,&length) else{
            if length<0{throw Failure.source(length)}
            guard length==0&&ptr==nil else{throw Failure.malformed};return nil
        }
        defer{np_asset_close(lease)}
        guard length>0,let ptr else{throw Failure.malformed}
        return try body(UnsafeRawBufferPointer(start:ptr,count:Int(length)))
    }
    func bind(core:NP1160NativeSession)throws->Bool{
        guard finished else{return false}
        return try core.bindTransition(handle)
    }
    func frame(core:NP1160NativeSession,phase:Float)throws->NP1160TransitionFrame?{
        var n=try core.transitionFrame(handle,phase:phase,into:&frameRows)
        if n>frameRows.count{frameRows=Array(repeating:0,count:max(n,frameRows.count*2));n=try core.transitionFrame(handle,phase:phase,into:&frameRows)}
        guard n>=0,n<=frameRows.count else{throw Failure.malformed}
        if n==0{return nil}
        guard let precise=try withData(6,{raw -> [Double] in
            guard raw.count==128 else{throw Failure.malformed}
            return Array(raw.bindMemory(to:Double.self))
        })else{throw Failure.malformed}
        let sky=try withData(7){raw -> [Double] in
            guard raw.count==144 else{throw Failure.malformed};return Array(raw.bindMemory(to:Double.self))
        }
        guard (sky != nil)==(frameRows[6]>0)else{throw Failure.malformed}
        return try NP1160TransitionFrame(Array(frameRows.prefix(n)),style:style,precise:precise,finalSky:sky)
    }
    func releaseMirror(){np_transition_release_mirror(handle)}
}

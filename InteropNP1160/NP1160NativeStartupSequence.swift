import Foundation
import NP1160Core
final class NP1160NativeStartupSequence{
    enum Failure:Error{case source(Int32),malformed,detail(String)}
    private let handle:UnsafeMutableRawPointer
    private var values=[Double](repeating:0,count:88)
    struct Frame{
        let rows:[Double]
        var flight:NP1160NativeStartupFlight.Frame{NP1160NativeStartupFlight.Frame(rows:Array(rows[0..<44]))}
        var stage:Int{Int(rows[44])}
        var ready:Bool{rows[49]==1}
        var tenths:Int{Int(rows[48])}
        var escort:Bool{rows[50]>0 && stage<3}
        var realClock:Double{rows[55]}
        var burn:SIMD4<Float>{SIMD4(Float(rows[68]),Float(rows[55]),1,Float(rows[70]))}
        var keep:Bool{rows[69]==1}
        var rect:SIMD4<Float>{let j=stage==0 ? 56:64;return SIMD4(Float(rows[j]),Float(rows[j+1]),Float(rows[j+2]),Float(rows[j+3]))}
        var title:SIMD4<Float>{SIMD4(Float(rows[60]),Float(rows[61]),Float(rows[62]),Float(rows[63]))}
        var flyPose:[SIMD4<Float>]{(0..<4).map{i in let j=71+4*i;return SIMD4(Float(rows[j]),Float(rows[j+1]),Float(rows[j+2]),Float(rows[j+3]))}}
        var flyPower:Float{Float(rows[87])}
        func hit(x:Double,y:Double)->Bool{
            if !ready{return false}
            if rows[53]==1{return true}
            if stage==0{let r=rect;return x>=Double(r.x)&&x<=Double(r.x+r.z)&&y>=Double(r.y)&&y<=706}
            if stage==2{let r=title;return x>=520&&x<=760&&y>=Double(r.y+r.w+6)&&y<=Double(r.y+r.w+55)}
            return false
        }
    }
    init(legacy:Bool=false)throws{guard let h=np_startup_sequence_open(legacy ? 1:0)else{throw Failure.malformed};handle=h}
    deinit{np_startup_sequence_close(handle)}
    func frame(dt:Double,effects:Int32,music:Int32,audio:Bool,visual:Bool,film:Bool,actions:Int32=0,x:Double=0,y:Double=0,scroll:Double=0,width:Int,height:Int)throws->Frame{
        guard width>0,height>0,width<=16384,height<=16384 else{throw Failure.malformed}
        let n=values.withUnsafeMutableBufferPointer{np_startup_sequence_frame(handle,dt,effects,music,audio ? 1:0,visual ? 1:0,film ? 1:0,actions,x,y,scroll,Int32(width),Int32(height),$0.baseAddress,88)}
        guard n==88,values.allSatisfy({$0.isFinite}),(0...6).contains(values[44]),values[48]>=0,values[48]<=1000 else{
            let info=(try? withData(-1){String(decoding:$0,as:UTF8.self)}) ?? "Unavailable"
            throw Failure.detail("Startup sequence frame \(n), size \(width)x\(height), effects \(effects), music work \(music), stage \(values[44]): \(info)")
        }
        return Frame(rows:values)
    }
    func handoff(dt:Double,seconds:Double,aspect:Double)throws->NP1160NativeStartupFlight.Frame{
        var row=[Double](repeating:0,count:44)
        let n=row.withUnsafeMutableBufferPointer{np_startup_sequence_handoff(handle,dt,seconds,aspect,$0.baseAddress,44)}
        guard n==44,row.allSatisfy({$0.isFinite})else{
            let info=(try? withData(-1){String(decoding:$0,as:UTF8.self)}) ?? "Unavailable"
            throw Failure.detail("Startup handoff \(n), seconds \(seconds), aspect \(aspect): \(info)")
        }
        return NP1160NativeStartupFlight.Frame(rows:row)
    }
    func withData<R>(_ attr:Int32,_ body:(UnsafeRawBufferPointer)throws->R)throws->R?{
        var ptr:UnsafeRawPointer?,length:Int32=0
        guard let lease=np_startup_sequence_data(handle,attr,&ptr,&length) else{throw Failure.source(length)}
        defer{np_asset_close(lease)}
        guard length>0,let ptr else{throw Failure.malformed}
        return try body(UnsafeRawBufferPointer(start:ptr,count:Int(length)))
    }
}

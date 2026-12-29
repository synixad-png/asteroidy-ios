import Foundation
import NP1160Core
final class NP1160NativeStartupFlight{
    enum Failure:Error{case source(Int32),malformed}
    private let handle:UnsafeMutableRawPointer
    private var values=[Double](repeating:0,count:44)
    struct Frame{
        let rows:[Double]
        var sky:[Double]{Array(rows[0..<18])}
        var time:Double{rows[18]}
        var actual:Double{rows[19]}
        var exposure:Double{rows[20]}
        var fov:Double{rows[21]}
        var dt:Double{rows[22]}
        var power:Float{Float(rows[23])}
        var columns:[SIMD4<Float>]{(0..<4).map{i in let j=24+4*i;return SIMD4(Float(rows[j]),Float(rows[j+1]),Float(rows[j+2]),Float(rows[j+3]))}}
        var light:SIMD4<Float>{SIMD4(Float(rows[40]),Float(rows[41]),Float(rows[42]),Float(rows[43]))}
    }
    init(finale:Bool,seed:[Double]=[0,0,0,0])throws{
        guard seed.count==4,seed.allSatisfy({$0.isFinite}),
              let h=seed.withUnsafeBufferPointer({np_startup_flight_open(finale ? 1:0,$0.baseAddress)})else{throw Failure.malformed}
        handle=h
    }
    deinit{np_startup_flight_close(handle)}
    func frame(dt:Double,yaw:Double=0,pitch:Double=0,mix:Double=0,zoom:Double=0,solar:Bool=false,aspect:Double)throws->Frame{
        let n=values.withUnsafeMutableBufferPointer{np_startup_flight_frame(handle,dt,yaw,pitch,mix,zoom,solar ? 1:0,aspect,$0.baseAddress,44)}
        guard n==44,values.allSatisfy({$0.isFinite}),values[18]>=0,values[19]>=0,values[20]>0,values[21]==100,values[22]>=0,values[22]<=0.15,values[39]==1 else{throw Failure.source(n)}
        return Frame(rows:values)
    }
    func withData<R>(_ attr:Int32,_ body:(UnsafeRawBufferPointer)throws->R)throws->R?{
        var ptr:UnsafeRawPointer?,length:Int32=0
        guard let lease=np_startup_flight_data(handle,attr,&ptr,&length) else{throw Failure.source(length)}
        defer{np_asset_close(lease)}
        guard length>0,let ptr else{throw Failure.malformed}
        return try body(UnsafeRawBufferPointer(start:ptr,count:Int(length)))
    }
}

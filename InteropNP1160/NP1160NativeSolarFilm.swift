import Foundation
import NP1160Core
final class NP1160NativeSolarFilm{
    enum Failure:Error{case source(Int32),malformed}
    private let handle:UnsafeMutableRawPointer
    private var values=[Float](repeating:0,count:416),info=[Int32](repeating:0,count:4)
    struct Mesh{
        let stride,vertices,indices:Int
        let sharesCaldera:Bool
    }
    struct Frame{
        let rows:[Float]
        var shot:Int{Int(rows[0])}
        var localTime:Float{rows[1]}
        var focal:Float{rows[6]}
        var portal:SIMD2<Float>{SIMD2(rows[7],rows[8])}
        var frameRect:SIMD4<Float>{SIMD4(rows[16],rows[17],rows[18],rows[19])}
        var escortMask:Int{Int(rows[12])}
        var jetCount:Int{Int(rows[13])}
        func matrix(_ i:Int)->[SIMD3<Float>]{precondition((0..<9).contains(i));let j=144+12*i;return (0..<4).map{k in let p=j+3*k;return SIMD3(rows[p],rows[p+1],rows[p+2])}}
        func escort(_ i:Int)->ArraySlice<Float>{precondition((0..<3).contains(i));let j=252+24*i;return rows[j..<j+24]}
        func stationColumns()->[SIMD4<Float>]{(0..<4).map{k in let j=372+k*4;return SIMD4(rows[j],rows[j+1],rows[j+2],rows[j+3])}}
    }
    init()throws{guard let h=np_solar_film_open()else{throw Failure.malformed};handle=h}
    deinit{np_solar_film_close(handle)}
    func mesh(_ id:Int32)throws->Mesh{
        let n=info.withUnsafeMutableBufferPointer{np_solar_film_mesh(handle,id,$0.baseAddress,4)}
        guard n==4,info[0]>=3,info[0]<=16,info[1]>0,info[2]>0,info[2]%3==0,info[3]==0||info[3]==1 else{throw Failure.source(n)}
        return Mesh(stride:Int(info[0]),vertices:Int(info[1]),indices:Int(info[2]),sharesCaldera:info[3]==1)
    }
    func withMeshData<R>(_ attr:Int32,_ body:(UnsafeRawBufferPointer)throws->R)throws->R?{try lease(id:attr,asset:false,body)}
    func withAsset<R>(_ id:Int32,_ body:(UnsafeRawBufferPointer)throws->R)throws->R?{try lease(id:id,asset:true,body)}
    private func lease<R>(id:Int32,asset:Bool,_ body:(UnsafeRawBufferPointer)throws->R)throws->R?{
        var ptr:UnsafeRawPointer?,length:Int32=0
        let handle=asset ? np_solar_film_asset(self.handle,id,&ptr,&length):np_solar_film_data(self.handle,id,&ptr,&length)
        guard let handle else{if length<0{throw Failure.source(length)};return nil}
        defer{np_asset_close(handle)}
        guard length>0,let ptr else{throw Failure.malformed}
        return try body(UnsafeRawBufferPointer(start:ptr,count:Int(length)))
    }
    func releaseMesh(){np_solar_film_release_mesh(handle)}
    struct Arrival{
        let rows:[Float]
        var mission:Int{Int(rows[0])};var time:Float{rows[1]};var outer:Float{rows[2]};var ship:Int{Int(rows[3])}
        var focal:Float{rows[5]};var fade:Float{rows[6]};var count:Int{Int(rows[8])};var trafficMask:Int{Int(rows[9])}
        var stationVisible:Bool{rows[10]>0}
        func columns(_ at:Int)->[SIMD4<Float>]{(0..<4).map{j in let k=at+j*4;return SIMD4(rows[k],rows[k+1],rows[k+2],rows[k+3])}}
        func rock(_ index:Int)->(id:Int,center:SIMD3<Float>,radius:Float,depth:Float){
            precondition((0..<count).contains(index));let j=192+index*6
            return(Int(rows[j]),SIMD3(rows[j+1],rows[j+2],rows[j+3]),rows[j+4],rows[j+5])
        }
    }
    func arrival(time:Float,mission:Int32,ship:Int32)throws->Arrival{
        var v=[Float](repeating:0,count:1920)
        let n=v.withUnsafeMutableBufferPointer{np_solar_film_arrival(handle,time,mission,ship,$0.baseAddress,1920)}
        guard n==1920,v.allSatisfy({$0.isFinite}),(0...288).contains(v[8]),(0...7).contains(v[9]),v[0]==Float(mission),v[3]==Float(ship) else{throw Failure.source(n)}
        return Arrival(rows:v)
    }
    func arrivalRockMatrices(expected:Int)throws->[Float]{
        var v=[Float](repeating:0,count:4896)
        let n=v.withUnsafeMutableBufferPointer{np_solar_film_arrival_rocks(handle,$0.baseAddress,4896)}
        guard n==Int32(expected),v.prefix(expected*17).allSatisfy({$0.isFinite}) else{throw Failure.source(n)}
        return Array(v.prefix(expected*17))
    }
    func frame(seconds:Double,width:Int,height:Int,handoff:Bool)throws->Frame{
        guard width>0,height>0,width<=16384,height<=16384 else{throw Failure.malformed}
        let n=values.withUnsafeMutableBufferPointer{np_solar_film_frame(handle,seconds,Int32(width),Int32(height),handoff ? 1:0,$0.baseAddress,416)}
        guard n==416,values.allSatisfy({$0.isFinite}),(0...3).contains(values[0]),values[12]>=0,values[12]<=7,values[13]>=0,values[13]<=12 else{throw Failure.source(n)}
        return Frame(rows:values)
    }
}

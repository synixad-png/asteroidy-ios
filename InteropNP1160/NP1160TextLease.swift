import Foundation

/// Native text may be empty: SolarLease returns nil, length 0 for an empty
/// array. A negative length is a real native error. Release nonempty leases
/// exactly once, including malformed UTF-8. Do not apply to binary assets.
enum NP1160TextLease {
    enum Failure:Error { case invalid(String,Int32) }
    static func decode(label:String, lease:UnsafeMutableRawPointer?, bytes:UnsafeRawPointer?, length:Int32, release:(UnsafeMutableRawPointer)->Void)throws->String{
        defer{if let lease{release(lease)}}
        if length == 0 {return ""}
        guard length>0,lease != nil,let bytes else{throw Failure.invalid(label,length)}
        if length==1 && bytes.load(as:UInt8.self)==0{return ""}
        guard let value=String(bytes:UnsafeRawBufferPointer(start:bytes,count:Int(length)),encoding:.utf8)else{throw Failure.invalid(label,-2)}
        return value
    }
}

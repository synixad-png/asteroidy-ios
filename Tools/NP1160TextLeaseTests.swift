import Foundation
@main struct NP1160TextLeaseTests {
    static func main() throws {
        let marker=UnsafeMutableRawPointer.allocate(byteCount:1,alignment:1)
        defer{marker.deallocate()}
        var closes=0,checks=0
        let release:(UnsafeMutableRawPointer)->Void={p in precondition(p==marker);closes+=1}
        func verify(_ value:Bool){precondition(value);checks+=1}
        let empty=try NP1160TextLease.decode(label:"HOME index 8",lease:nil,bytes:nil,length:0,release:release)
        verify(empty=="");verify(closes==0)
        let emptyLease=try NP1160TextLease.decode(label:"empty lease",lease:marker,bytes:nil,length:0,release:release)
        verify(emptyLease=="");verify(closes==1)
        for label in ["New game","KONTYNUUJ","KAMPANIA","WYJŚCIE","Neues Spiel","Продолжить","NEW HOME",""] {
            let b=Array(label.utf8)
            let previous=closes
            let got=try b.withUnsafeBytes{ptr in try NP1160TextLease.decode(label:"UI",lease:b.isEmpty ? nil:marker,bytes:ptr.baseAddress,length:Int32(b.count),release:release)}
            verify(got==label);verify(closes==previous+(b.isEmpty ? 0:1))
        }
        let sentinel=try [UInt8(0)].withUnsafeBytes{ptr in try NP1160TextLease.decode(label:"legacy sentinel",lease:marker,bytes:ptr.baseAddress,length:1,release:release)}
        verify(sentinel=="")
        for code in [Int32(-1),Int32(1)]{
            let previous=closes
            do{_ = try NP1160TextLease.decode(label:"invalid",lease:marker,bytes:nil,length:code,release:release);preconditionFailure("accepted invalid pointer/length")}catch{verify(closes==previous+1)}
        }
        let previous=closes
        do{_ = try [UInt8(0xff)].withUnsafeBytes{ptr in try NP1160TextLease.decode(label:"invalid UTF8",lease:marker,bytes:ptr.baseAddress,length:1,release:release)};preconditionFailure("accepted invalid UTF8")}catch{verify(closes==previous+1)}
        print("NP1160_TEXT_LEASE_PASS checks=\(checks), releases=\(closes)")
    }
}

#if NP1160_NATIVE_CORE
import Foundation
import CryptoKit
import NP1160Core

/// Same existing baked-GLB decoder for all five source hull types.
enum NP1160NativeShipSource {
    enum Failure:Error {case checksum,unknownShip}
    enum Kind:Int {case kestrel=0,vanguard=1,bastion=2,patrol=3,interceptor=4}
    struct Asset {let mesh:SourceBakedShipMesh;let texture:Data}
    private struct Spec {
        let mesh,texture:NP1160NativeAssets.Source
        let magic,engines:Int
        let meshHash,textureHash:String
    }
    private static let specs:[Kind:Spec]=[
       .kestrel:.init(mesh:.kestrelMesh,texture:.kestrelBase,magic:6031,engines:2,
            meshHash:"9652c1ab9db5bbe75135c005df9d32e4147c1393615d4b2822d4c295b93ae34a",textureHash:"f6a717ad7a50497da5ee232e50dc156f946081cef98d9d258c30ce26008fcba6"),
       .vanguard:.init(mesh:.vanguardMesh,texture:.vanguardBase,magic:4311,engines:2,
            meshHash:"f5d6d0107437fa54c3e8505f9adfbf6143cc877cb970eef687603609e26f9f4a",textureHash:"2945f711a6b559bfb5fdfb79750a2f2f77e2071aa5f3f4173eb450bce81b8b95"),
       .bastion:.init(mesh:.bastionMesh,texture:.bastionBase,magic:6061,engines:2,
            meshHash:"5b9257d55d403a28ef37d370f95a1796e236b7bef34a695a313b1a48450baca6",textureHash:"4882d508b527d1f13171cf72d732addbaf393681d37942378be5b39ef09fe65e"),
       .patrol:.init(mesh:.patrolMesh,texture:.patrolBase,magic:6411,engines:0,
            meshHash:"a3ce983a2ed0be00b4c5a5fa48be9d4423c34bb7e6114b23793550015577aa2b",textureHash:"40d21b4db15081675e1102dd47c03adee04ebdb10a35dcc77fadf62a061bd03e"),
       .interceptor:.init(mesh:.interceptorMesh,texture:.interceptorBase,magic:6421,engines:0,
            meshHash:"51311b587c63821b4f8c54a6430f089848ef1144f170c0e1c2ed0fbfb061367f",textureHash:"66b8c3d98afe0175dfdcb6f56ebde0a67364b9edee336fc55d73b41a91a37b8f")]
    private static func digest(_ data:Data)->String{
        SHA256.hash(data:data).map{String(format:"%02x",$0)}.joined()
    }
    static func load(_ kind:Kind)throws->Asset {
        guard let spec=specs[kind] else {throw Failure.unknownShip}
        // Take an owned copy because SourceBakedShipMesh retains its vertex
        // Data. No additional resource file nor permanent second source bank.
        let meshBytes=try NP1160NativeAssets.ownedData(spec.mesh)
        let texture=try NP1160NativeAssets.ownedData(spec.texture)
        guard digest(meshBytes)==spec.meshHash,digest(texture)==spec.textureHash else{throw Failure.checksum}
        let mesh=try SourceBakedShipMesh(data:meshBytes,expectedMagic:spec.magic,expectedEngines:spec.engines)
        return Asset(mesh:mesh,texture:texture)
    }
}
#endif

#if NP1160_NATIVE_CORE
import Foundation
import CryptoKit
import GLTFKit2
import NP1160Core

/// Use the old port's existing pinned GLTFKit2 rather than a new decoder.
/// The native core is the only resource bank. The loader owns one transient
/// input buffer; GLTFKit2 may retain it with the scene, so never borrow a lease
/// across its asynchronous import. Renderer owns the resulting loaded scene.
enum NP1160VerifiedGLB {
    enum Failure:Error {case unsupportedSurface(Int32),checksum,missingScene,asset(String)}
    typealias Source=NP1160NativeAssets.Source
    static func planetSource(frame:NPRenderFrame)throws->Source {
        // Surface enum comes from actual PC MissionPlanetCatalog1160.
        switch frame.planet_surface {
            case 2:return .boreas
            case 3:return .mirror
            case 4:return .morph
            case 7:return .eclipse
            default:throw Failure.unsupportedSurface(frame.planet_surface)
        }
    }
    private static let digests:[Source:String]=[
        .boreas:"ba8b4b5cc15cec0edb6851c4ea49171e2c18218a2cabeb878d3882c9b09f31a2",
        .mirror:"29f5b9f7d1cb8a94e52b677c4f3449b1016bc2ec3614b4447bbab7f772247fc9",
        .eclipse:"807af6b5df0c005e441e5ec7038aeb9c0abd23f9e1c32cae15481fc9bfe1da47",
        .morph:"b8e8244fc6b0cad622cbdb2b28a165f1d68a2637c1cc582273ced989b36f926a",
        .cargo:"c4fa27914f2b0924dbca570a0339faee3ab7e51fc367333c2bc491113f16c98d",
        .carrier:"5fa13e387513fc1e317f071349a0c37143bd382dd6d9525e492bf769d104fcf8",
        .station:"3d19698ccc89e5eb30b41d1758e4abad1fd1fb7a4c3cfd677627cdc768d16121",
        .burrowSerpent:"f2ca20aa615767633221a32cf6e7346dc70b9ba1025d2caad55dccd60553a281",
        .newHomeRocks:"d5b16b8cb8069374fdffa7f55e1d4154b5803ba71078d0796edf806c03246ec6",
        .ferrofluidRocks:"632dc8d390e821e16701f73b8df37974b62f1894c8ee87d599399a51fea82094",
        .eclipseRocks:"393e9e25d1d57636c052f6e53bc4960889faf14dcd88a90295e0190db8057880",
        .itemShield:"531f1d49ea9782a2c40ce6870cd308d067461cc5f80cfaefc659f3db4ffe5a62",
        .itemBoost:"6f7a083b493b029f4907988b55dbf9cdc49c7d5d187e023fa20521319b494362",
        .itemEnergy:"df9c3a85ef45d55d3ce08d9d82ec9ec1f0ec1b8c2cdf06fb35550eb96aa3aca1",
        .itemBomb:"e8787ce4b11c8b44b6b710a93419b0c8cc263cafe27c35e580b0c4cb8bffaaee",
        .itemCoins:"8167febba1998ca142a2d1966bc1bdfb81d760c8731ac3fe84d902684c5bb588",
        .relayNexus:"cd7a411655fe8a3211220a793c811c606fc9cc05b9e32bb6f30f74b8a721c288",
        .relaySentinel:"c50a3b8d4fcad36bc4bf0f4c387183f04d7d52267568fbe2ac96915c04025207",
        .relayForge:"ebbf75c1244715578be09299100b3dfa1323dcb072cb306f81034803e39fd9a5",
        .relayOverlord:"d27288d053e5ed27c190c97b67d403747af50061d656199e7796057ea1c632e3",
        .relayMonolith:"fee512fbff7abfac26d2a940d0d9494d3f6ccb958cb80b15ecf95eb5dc62a318",
        .relayBastion:"2b51073790a6a834b1c0adffe9270a6084e58141acebc4a1b75574c3c6032219",
        .robot615:"71ea13d68abb7278c8518b51c049a086b4211d6f7d673f4463d0965eafb9cb6f",
        .robot640:"5a2676e425e4d139751d79470b4aa8b99556f0d82a1f1b15ccda819345e37405",
        .eclipseSerpent:"f561d3cf3492c991bbb103f118a2c7a9501469a58e66ff8d014bc510113fd957",
        .astralSerpent:"acdeeb3ab76d08058431741f83fd01be1c076362c9b3c434a30b4d05c590d4f3",
        .walker629:"669ed60b73f7d742fc55be75e24fc91a82ff8a044baeacf919608df4791f0b81"
    ]
    /// Call on the existing scene loading queue, never during draw(in:).
    static func beginLoad(_ source:Source,
                          completion:@escaping(Result<GLTFAsset,Error>)->Void) {
        do{
            guard let expected=digests[source] else{throw Failure.checksum}
            let bytes=try NP1160NativeAssets.ownedData(source)
            let actual=SHA256.hash(data:bytes).map{String(format:"%02x",$0)}.joined()
            guard expected==actual else {throw Failure.checksum}
            GLTFAsset.load(with:bytes,options:[:]) { _,status,asset,error,_ in
                if status == .error {
                    completion(.failure(Failure.asset("\(source): \(bytes.count) B, SHA \(actual): \(String(describing:error ?? Failure.missingScene))")))
                }else if status == .complete {
                    guard let asset,asset.defaultScene != nil || !asset.scenes.isEmpty else{
                        completion(.failure(Failure.missingScene));return
                    }
                    completion(.success(asset))
                }
            }
        }catch{completion(.failure(Failure.asset("\(source): \(error)")))}
    }
}
#endif

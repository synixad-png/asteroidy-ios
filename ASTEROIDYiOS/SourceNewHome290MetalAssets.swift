import Foundation
import CryptoKit
import MetalKit

/// One byte-verified GPU allocation for the original PC v602 NewHome290 H290
/// geometry (172208 GLB triangles), base JPEG and source-generated lava map.
/// W3 menu preview and orbital gameplay share these SAME immutable GPU buffers.
/// No replacement meshes, duplicated GPU uploads or run-time conversions.
final class SourceNewHome290MetalAssets {
    enum SourceError:Error {case missing,invalid,metal}
    // Reuse this exact MTLDevice object for both source-planet views;
    // a separate MTLCreateSystemDefaultDevice() wrapper could defeat the
    // per-device identity cache and duplicate the 24.8 MB geometry.
    static let defaultDevice:MTLDevice? = MTLCreateSystemDefaultDevice()
    static let geometrySHA256="e93a0bbafc9bb50a25726a828ada81f36675bf88d802c5a8f985b89b6dc96c1b"
    static let baseSHA256="4987f35cd6f021fd98794f406c641f4853c538a82b10625e6b79e860c8a787c0"
    static let glowSHA256="6f1debd175f52b7ce1fbc687e9977597335ee432858d7d6d6e47cf66b5f9aa39"
    #if NP1160_NATIVE_CORE
    static let nativeBaseSHA256="d770c5ba764d1d353a6c3c8103b8171ffdfa3b5af6780c68b518fb6d6442cc8b"
    static let nativeGlowSHA256="e0a72048da3b6daf24d57368b392953f5fd0e3f33951109764b351ce97ea6d4a"
    #endif
    static let terrainVertices=514176
    static let armorVertices=2448
    static let vertexStride=48
    private static let lock=NSLock()
    private struct CacheKey:Hashable {let device:ObjectIdentifier;let native:Bool}
    private static var cached:[CacheKey:SourceNewHome290MetalAssets]=[:]

    let vertices:MTLBuffer
    let base:MTLTexture
    let glow:MTLTexture

    private static func checkedResource(_ name:String,_ ext:String,_ hash:String)
        throws -> Data {
        guard let url=Bundle.main.url(forResource:name,withExtension:ext)
            ?? Bundle.main.url(forResource:name,withExtension:ext,subdirectory:"Assets"),
              let data=try? Data(contentsOf:url)
        else {throw SourceError.missing}
        let digest=SHA256.hash(data:data)
            .map {String(format:"%02x",$0)}.joined()
        guard digest==hash else {throw SourceError.invalid}
        return data
    }

    #if NP1160_NATIVE_CORE
    private static func checkedNative<R>(_ source:NP1160NativeAssets.Source,
                  _ hash:String,_ consume:(Data)throws->R) throws -> R {
        try NP1160NativeAssets.withData(source) { data in
            let digest=SHA256.hash(data:data).map{String(format:"%02x",$0)}.joined()
            guard digest==hash else {throw SourceError.invalid}
            return try consume(data)
        }
    }
    #endif

    static func resourcesAvailable() -> Bool {
        return ["W3HomePlanet290OriginalGPU.bin","W3HomePlanet290Base.dat",
                "W3HomePlanet293Glow.dat"].allSatisfy { name in
            let ns=name as NSString
            return Bundle.main.url(forResource:ns.deletingPathExtension,
                                   withExtension:ns.pathExtension) != nil ||
                   Bundle.main.url(forResource:ns.deletingPathExtension,
                                   withExtension:ns.pathExtension,
                                   subdirectory:"Assets") != nil
        }
    }

    private init(device:MTLDevice,nativeSource:Bool) throws {
        #if NP1160_NATIVE_CORE
        if nativeSource {
        vertices=try Self.checkedNative(.homeVertices,Self.geometrySHA256) { mesh in
            guard mesh.count==(Self.terrainVertices+Self.armorVertices)*Self.vertexStride,
                  let buffer=mesh.withUnsafeBytes({ raw in raw.baseAddress.flatMap{
                      device.makeBuffer(bytes:$0,length:raw.count,options:[])
                  }}) else {throw SourceError.invalid}
            return buffer
        }
        let loader=MTKTextureLoader(device:device)
        let options:[MTKTextureLoader.Option:Any]=[
            .SRGB:false,.generateMipmaps:true,.origin:MTKTextureLoader.Origin.topLeft]
        base=try Self.checkedNative(.homeBase,Self.nativeBaseSHA256) {
            try NP1160TextureLoader.load(device,$0,options,label:"NEW HOME base")
        }
        glow=try Self.checkedNative(.homeHeat,Self.nativeGlowSHA256) {
            try NP1160TextureLoader.load(device,$0,options,label:"NEW HOME heat")
        }
        guard base.width==4096,base.height==2048,glow.width==4096,glow.height==2048,
              base.mipmapLevelCount>1,glow.mipmapLevelCount>1 else {throw SourceError.invalid}
        return
        }
        #endif
        let mesh=try Self.checkedResource("W3HomePlanet290OriginalGPU","bin",
                                         Self.geometrySHA256)
        guard mesh.count == (Self.terrainVertices + Self.armorVertices) * Self.vertexStride
        else {throw SourceError.invalid}
        guard let buffer=mesh.withUnsafeBytes({ raw in
            raw.baseAddress.flatMap {
                device.makeBuffer(bytes:$0,length:mesh.count,options:[])
            }
        }) else {throw SourceError.metal}
        vertices=buffer
        let loader=MTKTextureLoader(device:device)
        let options:[MTKTextureLoader.Option:Any]=[
            .SRGB:false,.generateMipmaps:false,
            .origin:MTKTextureLoader.Origin.topLeft]
        base=try loader.newTexture(data:Self.checkedResource(
            "W3HomePlanet290Base","dat",Self.baseSHA256),options:options)
        glow=try loader.newTexture(data:Self.checkedResource(
            "W3HomePlanet293Glow","dat",Self.glowSHA256),options:options)
    }

    static func shared(device:MTLDevice,nativeSource:Bool=false) throws -> SourceNewHome290MetalAssets {
        lock.lock()
        defer {lock.unlock()}
        let key=CacheKey(device:ObjectIdentifier(device),native:nativeSource)
        if let existing=cached[key] {return existing}
        let original=try SourceNewHome290MetalAssets(device:device,nativeSource:nativeSource)
        cached[key]=original
        return original
    }
}

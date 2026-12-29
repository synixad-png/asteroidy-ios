import Foundation
import NP1160Core

/// Borrow the original native core's assets without a second file bank.
/// Data is valid only for the duration of the body; consumers must copy to
/// their final GPU allocation before returning.
enum NP1160NativeAssets {
    enum Source: Int32 {
        case homeBase = 1, homeHeat, homeVertices, homeTerrain, homeGrain, homeHeight
        case boreas,mirror,eclipse,morph,aetherTerrain,aetherCrystals,aetherArcs
        case kestrelMesh,kestrelBase,vanguardMesh,vanguardBase,bastionMesh,bastionBase
        case patrolMesh,patrolBase,interceptorMesh,interceptorBase,kestrelPbr,bastionPbr,station,burrowSerpent
        case newHomeRocks,ferrofluidRocks,mirrorRockGeometry,eclipseRocks,triangleRockGeometry
        case itemShield,itemBoost,itemEnergy,itemBomb,itemCoins,vanguardNormal,vanguardRough,filmRock,filmLava,filmPanorama,missionStars,mirrorPanels,triangleContours,triangleWire,amigaTerrain,amigaRock,legacyRocks,cargo,carrier,cargoEnvironment,cargoBrdf,cargoSockets,astralBoss,lanceMesh,radialSprite,relayNexus,relaySentinel,relayForge,relayOverlord,relayMonolith,relayBastion,robot615,robot640,eclipseSerpent,astralSerpent,walker629,astralSerpentGeometry,gasNoise,atmosphereHome,atmosphereMirror,atmosphereEclipse,atmosphereMorph,atmosphereProxy,smokeRelief,smokeCinder,blackOptical,lensAtlas,volcanoVents,defensePanels,guardianMesh,crabHull,portalRibbon,portalDebris,portalSpawn,portalShaftHome,portalShaftBoreas,portalShaftMirror,portalShaftEclipse,portalShaftMorph,portalShaftAether,portalRim,trophyAlloy,trophyCore,finaleAtlasEn,finaleAtlasDe,finaleAtlasRu,startupLogo,startupDigits,startupPrompt,mainArt, orbitBelt, wheelIcons, hudPlanetarium
        var isRelay:Bool{(58...63).contains(rawValue)}
        var isRigidRobot:Bool{(64...66).contains(rawValue)||rawValue==68}

    }
    enum Failure: Error { case unavailable(Source) }
    static func withBytes<R>(_ source: Source,
                             _ body: (UnsafeRawBufferPointer) throws -> R) throws -> R {
        var address: UnsafeRawPointer?
        var count: Int32 = 0
        guard let lease=np_asset_open(source.rawValue,&address,&count) else {throw Failure.unavailable(source)}
        defer {np_asset_close(lease)}
        guard let address,count>0 else {throw Failure.unavailable(source)}
        return try body(UnsafeRawBufferPointer(start: address, count: Int(count)))
    }
    /// Owned data for an asynchronous framework that may retain its input.
    /// No additional disk copy; the original resource bank stays canonical.
    static func ownedData(_ source:Source)throws->Data {
        try withBytes(source){raw in
            guard let base=raw.baseAddress else {throw Failure.unavailable(source)}
            return Data(bytes:base,count:raw.count)
        }
    }
    static func withData<R>(_ source: Source, _ body: (Data) throws -> R) throws -> R {
        try withBytes(source) { raw in
            guard let base=raw.baseAddress else {throw Failure.unavailable(source)}
            let bytes=UnsafeMutableRawPointer(mutating:base)
            return try body(Data(bytesNoCopy: bytes, count: raw.count, deallocator: .none))
        }
    }
}

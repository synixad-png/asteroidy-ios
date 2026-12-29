import Foundation
import NP1160Core

/// One authoritative presentation buffer, indexed into batches without
/// computing or modifying simulation state. Unsupported special actors
/// remain individually reported so a renderer cannot silently replace them.
struct NP1160ActorBatchPlan {
    enum Family: Int,Hashable {
        case homeRock,boreasRock,mirrorRock,eclipseRock,triangleRock,crystalRock,amigaRock,legacyRock
        case kestrel,patrol,interceptor,shield,boost,energy,bomb,coin,planetSurface,orbitCargo,orbitCarrier,orbitStation,relay,convoy,robot,burrow,skyBoreas
        var isEnemy:Bool{self == .kestrel || self == .patrol || self == .interceptor}
        var isPickup:Bool{self == .shield || self == .boost || self == .energy || self == .bomb || self == .coin}
        var glbRock:Bool{self == .homeRock || self == .boreasRock || self == .eclipseRock}
        var isRock:Bool{
            switch self{case .homeRock,.boreasRock,.mirrorRock,.eclipseRock,.triangleRock,.crystalRock,.amigaRock,.legacyRock:return true;default:return false}
        }
    }
    struct Key: Hashable {
        let family:Family
        let variant:Int32
    }
    static func key(for actor:NPRenderActor,mission:Int32)->Key? {
        switch actor.matrix_kind {
        case 1:
            let family:Family
            switch mission{
            case 1...4:family = .homeRock
            case 5...8:family = .boreasRock
            case 9...12:family = .mirrorRock
            case 13...16:family = .eclipseRock
            case 17...20:
                // The exact PC triangle path excludes short-lived shards.
                family=actor.life<=0 ? .triangleRock : mission==20 ? .crystalRock : .legacyRock
            case 21...24:family = .crystalRock
            case 25:family = .amigaRock
            default:return nil
            }
            return Key(family:family,variant:family == .amigaRock ? 0:actor.asset_variant)
        case 2:
            switch actor.asset_variant{
            case 0:return Key(family:.kestrel,variant:actor.flags&64 != 0 ? -1:0)
            case 3:return Key(family:.patrol,variant:actor.flags&64 != 0 ? -1:0)
            case 4:return Key(family:.interceptor,variant:actor.flags&64 != 0 ? -1:0)
            default:return nil
            }
        case 3:
            switch actor.asset_variant{
            case 0:return Key(family:.shield,variant:0)
            case 1:return Key(family:.boost,variant:0)
            case 2:return Key(family:.energy,variant:0)
            case 3:return Key(family:.bomb,variant:0)
            case 4:return Key(family:.coin,variant:0)
            default:return nil
            }
        case 4:return Key(family:.convoy,variant:actor.flags&256 != 0 ? 1:0)
        default:return nil
        }
    }
    /// Ordered batches: preserve the first encounter of each asset, and the
    /// order inside each batch. No per-actor material/mesh allocation.
    private var knownKeys:[Key]=[]
    private(set) var keys:[Key]=[]
    private(set) var indices:[Key:[Int]] = [:]
    private(set) var unbatched:[Int]=[]
    mutating func update(frame:NPRenderFrame,actors:UnsafeBufferPointer<NPRenderActor>){
        // Keep key storage and contiguous member arrays across frames. No
        // sort of actor references, no GLB reload and no synthetic objects.
        keys.removeAll(keepingCapacity:true)
        unbatched.removeAll(keepingCapacity:true)
        for key in knownKeys{indices[key]?.removeAll(keepingCapacity:true)}
        for i in actors.indices {
            guard let key=Self.key(for:actors[i],mission:frame.level) else{
                unbatched.append(i);continue
            }
            if indices[key]==nil{knownKeys.append(key)}
            if indices[key]?.isEmpty != false{keys.append(key)}
            indices[key,default:[]].append(i)
        }
    }
}

#if NP1160_NATIVE_CORE
import Foundation

/// Touch is an input adapter, not duplicate mechanics: held buttons map to
/// the existing native frame flags; one-shot actions use source commands.
enum NP1160TouchPolicy {
    enum Route{case combat,tunnel,orbit,trophy,cinematic,none}
    enum Action:CaseIterable{case move,aim,fire,shield,lance,armory,boost,bomb,up,down,recenter,view,skip,pause
        var holdBit:Int32?{
            switch self{case .fire:return 1;case .lance:return 2;case .shield:return 4;case .armory:return 16;case .boost:return 32;case .up:return 128;case .down:return 256;case .recenter:return 512;default:return nil}
        }
        var names:[String]{
            switch self{
            case .move:return ["MOVE","RUCH","FLUG","ДВИЖЕНИЕ"]
            case .aim:return ["AIM","CEL","ZIEL","ПРИЦЕЛ"]
            case .fire:return ["FIRE","STRZAŁ","FEUER","ОГОНЬ"]
            case .shield:return ["SHIELD","TARCZA","SCHILD","ЩИТ"]
            case .lance:return ["LANCE","LANCE","LANCE","LANCE"]
            case .armory:return ["ARMORY","UZBROJENIE","WAFFEN","ОРУЖИЕ"]
            case .boost:return ["BOOST","DOPALACZ","SCHUB","ФОРСАЖ"]
            case .bomb:return ["BOMB","BOMBA","BOMBE","БОМБА"]
            case .up:return ["UP","W GÓRĘ","HOCH","ВВЕРХ"]
            case .down:return ["DOWN","W DÓŁ","RUNTER","ВНИЗ"]
            case .recenter:return ["CENTER","CENTRUJ","ZENTRIEREN","ЦЕНТР"]
            case .view:return ["FPP / TPP","FPP / TPP","FPP / TPP","FPP / TPP"]
            case .skip:return ["SKIP","POMIŃ","ÜBERSPRINGEN","ПРОПУСТИТЬ"]
            case .pause:return ["PAUSE","PAUZA","PAUSE","ПАУЗА"]
            }
        }
        func title(_ lang:Int)->String{names[max(0,min(3,lang))]}
    }
    static func actions(_ route:Route)->[Action]{
        switch route{
        case .combat:return [.move,.aim,.shield,.lance,.armory,.boost,.fire,.bomb,.pause]
        case .tunnel:return [.move,.boost,.fire,.bomb,.pause]
        case .orbit:return [.move,.aim,.up,.down,.recenter,.fire,.pause]
        case .trophy:return [.view,.skip,.pause]
        case .cinematic:return [.skip,.pause]
        case .none:return []
        }
    }
}
#endif

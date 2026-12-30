#if NP1160_NATIVE_CORE || NP1160_HUD_LABEL_POLICY_TEST
import Foundation

/// Only combat Canvas text leases are filtered. The first 20 labels are
/// always read, so widget layout/hiding cannot change their semantics.
/// The remaining labels have explicit visibility gates in NP1160CombatHUDOverlay.
/// Hidden labels remain empty placeholders; the original 33-entry contract
/// and exact native text for every drawable label are preserved.
enum NP1160HUDLabelPolicy{
    static func mask(_ r:[Float])->UInt64{
        guard r.count==392,r[0]>0 else{return 0}
        var m:UInt64=(1<<20)-1
        func include(_ i:Int){m |= UInt64(1)<<i}
        if r[26]>0{include(20)}
        if r[13]>0{include(21)}else if r[27]>0{include(22)}else if r[28]>0{include(23)}
        if r[25]>0{include(24);include(25)}
        if r[23]>0{include(26)}
        if r[18]>0{include(27);include(28);include(29);if r[21]>0{include(30)}}
        if r[29]>0{include(31)}
        if r[33]>0{include(32)}
        return m
    }
    static func labels(_ rows:[Float],read:(Int32)throws->String)throws->[String]{
        let required=mask(rows);guard required != 0 else{return []}
        var result=[String](repeating:"",count:33)
        for i in 0..<33 where required & (UInt64(1)<<i) != 0 {
            result[i]=try read(Int32(i))
        }
        return result
    }
}
#endif

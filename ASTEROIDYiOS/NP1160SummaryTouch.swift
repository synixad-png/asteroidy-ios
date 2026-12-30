#if NP1160_NATIVE_CORE
import Foundation

/// A UIKit tap may occur between fixed 120Hz ticks. Keep the one-shot input
/// until a real native tick consumes it, never beyond the summary route.
struct NP1160SummaryTouch{
    private(set) var pending=false
    mutating func request(active:Bool,blocked:Bool){
        if active && !blocked{pending=true}
    }
    mutating func wantsFire(active:Bool,blocked:Bool)->Bool{
        if !active || blocked{pending=false}
        return pending
    }
    mutating func consume(ticks:Int){if ticks>0{pending=false}}
    mutating func cancel(){pending=false}
    static func title(language:Int32)->String{
        ["TAP TO CONTINUE","DOTKNIJ, ABY KONTYNUOWAĆ","TIPPE, UM FORTZUFAHREN","КОСНИТЕСЬ, ЧТОБЫ ПРОДОЛЖИТЬ"][Int(max(0,min(3,language)))]
    }
}
#endif

#if targetEnvironment(simulator) || NP1160_PREVIEW_CLOCK_TEST
import Foundation
enum NP1160PreviewClock {
    static func advanced(_ status:String)->Bool {
        let sections=status.split(separator:"·",omittingEmptySubsequences:false)
        guard sections.count==2 else{return false}
        let prefix=String(sections[0]).trimmingCharacters(in:.whitespaces).uppercased()
        guard ["PREVIEW:","ODSŁUCH:","VORHÖREN:","ПРОСЛУШИВАНИЕ:"].contains(where:{prefix.hasPrefix($0)}) else{return false}
        let clock=String(sections[1]).trimmingCharacters(in:.whitespaces).split(separator:":",omittingEmptySubsequences:false)
        guard clock.count==2,let minutes=Int(clock[0]),let seconds=Int(clock[1]),minutes>=0,seconds>=0,seconds<60 else{return false}
        return minutes>0 || seconds>0
    }
}
#endif

import Foundation
@main struct NP1160PreviewClockTest {
    static func main() {
        let cases=[("PREPARING: Event Horizon · Mastering and loop preparation",false),("PREVIEW: Astral Gate · 0:00",false),("PREVIEW: Astral Gate · 0:01",true),("PREVIEW: Event Horizon – Far Beyond · 1:59",true),("ODSŁUCH: A · 0:02",true),("VORHÖREN: A · 0:02",true),("ПРОСЛУШИВАНИЕ: A · 0:02",true),("PREPARING: A · 0:01",false),("PREVIEW: A · 1:60",false)]
        for (status,expected) in cases{precondition(NP1160PreviewClock.advanced(status)==expected,status)}
        print("SIM_AUDIO_MARKER_PASS checked=\(cases.count)")
    }
}

#if NP1160_NATIVE_CORE
import Metal
/// PC WantMissionFilm: New Home active mission uses hybrid gamma-encoded
/// RGBA16F; other combat missions keep the original normalized RGBA8.
/// Sky sprites, MIRROR atlas, depth, resource bakes and the display remain
/// independently typed, never silently switched to HDR.
enum NP1160SceneFormat {
    static func main(_ mission:Int32)->MTLPixelFormat{(1...4).contains(mission) ? .rgba16Float:.bgra8Unorm}
}
#endif

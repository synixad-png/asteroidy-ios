import Foundation
/// PC Coop62.PaletteTints62 and Renderer.FlatUiPalette141.
/// iOS actual mode/scene come from the original C# campaign state.
enum NP1160PalettePolicy{
    static let colors:[SIMD3<UInt8>]=[SIMD3(255,255,255),SIMD3(255,208,153),SIMD3(162,215,255),SIMD3(181,255,185),SIMD3(222,173,255)]
    static func color(_ choice:Int)->SIMD3<UInt8>{colors.indices.contains(choice) ? colors[choice]:colors[0]}
    static func active(choice:Int,mode:Int32,scene:Int32,photo:Bool,finale:Bool)->Int{
        guard colors.indices.contains(choice),!finale else{return 0}
        if mode==2 && !photo{return 0}
        if mode==0 || mode==3 || mode==4 || mode==5 || mode==7{return 0}
        if scene==0 || scene==3 || scene==4 || scene==5 || scene==7 || scene==10{return 0}
        return choice
    }
}

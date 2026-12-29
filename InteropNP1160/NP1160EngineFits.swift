import Foundation
/// Generated from original NP1160 OrbitalEngine1107.cs measured nozzle fits.
/// Same model coordinates, radii, lengths and animation; no new assets.
enum NP1160EngineFits {
    struct Nozzle {let root:SIMD3<Float>;let aperture,length:Float}
    static let source:[Int:[Nozzle]]=[
        0: [
            Nozzle(root:SIMD3(-0.2869,-1.1494,0.1009),aperture:0.044,length:0.53),
            Nozzle(root:SIMD3(0.2869,-1.1515,0.1009),aperture:0.044,length:0.53),
            Nozzle(root:SIMD3(-0.3373,-1.0784,-0.1328),aperture:0.075,length:0.81),
            Nozzle(root:SIMD3(0.3373,-1.0785,-0.1328),aperture:0.075,length:0.81),
        ],
        4: [
            Nozzle(root:SIMD3(0,-1.1052,-0.0239),aperture:0.085,length:0.92),
        ],
        3: [
            Nozzle(root:SIMD3(-0.3108,-0.8978,-0.0372),aperture:0.081,length:0.77),
            Nozzle(root:SIMD3(0.3002,-0.8987,-0.0319),aperture:0.081,length:0.77),
        ],
    ]
    static let cargoFit:[Nozzle]=[
        Nozzle(root:SIMD3(-0.4552,0.05656,-0.05381),aperture:0.01838,length:0.32),
        Nozzle(root:SIMD3(-0.4564,0.12175,-0.07000),aperture:0.01794,length:0.32),
        Nozzle(root:SIMD3(-0.4565,0.17731,-0.04988),aperture:0.01619,length:0.32),
        Nozzle(root:SIMD3(-0.4560,0.05656,0.05294),aperture:0.01838,length:0.32),
        Nozzle(root:SIMD3(-0.4574,0.12219,0.07000),aperture:0.01794,length:0.32),
        Nozzle(root:SIMD3(-0.4567,0.17731,0.04944),aperture:0.01619,length:0.32)
    ]
    static func cargo(sockets:[SIMD3<Float>],canonical:Bool)->[Nozzle]{
        sockets.enumerated().map{i,p in
            canonical && cargoFit.indices.contains(i) ? cargoFit[i]:Nozzle(root:p,aperture:0.025,length:0.32)
        }
    }
    static func cargoLength(clock:Float,index:Int,mission:Int32)->Float{
        0.32+0.040*sin(clock*5.5+Float(index%3)*0.9+Float(index/3)*1.7+Float(mission)*0.11)
    }
    static func length(_ nozzle:Nozzle,clock:Float,index:Int)->Float{
        nozzle.length*(0.97+0.06*sin(clock*5.5+Float(index)*1.7))
    }
}

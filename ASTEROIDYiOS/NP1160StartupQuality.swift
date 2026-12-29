import Foundation
/// Original PC startup quality thresholds and hysteresis from DrawStartupSpaceCore970.
struct NP1160StartupQuality {
    private(set) var value:Float=0.48
    private var time=0.0,frames=0,slow=0,fast=0
    mutating func step(dt:Double,locked:Bool){
        time+=dt;frames+=1
        if !locked&&time>1.6{
            let fps=Double(frames)/time
            if fps<39{slow+=1;fast=0}else if fps>57{fast+=1;slow=0}else{slow=0;fast=0}
            if slow>=2{value=max(0.28,value-0.07);slow=0}
            if fast>=4{value=min(0.61,value+0.04);fast=0}
            time=0;frames=0
        }
    }
}

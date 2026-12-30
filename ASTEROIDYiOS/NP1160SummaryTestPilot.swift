#if NP1160_NATIVE_CORE && targetEnvironment(simulator)
import Foundation
import simd
import NP1160Core
import OSLog

/// Simulator-only accelerated *real* native combat. No direct writes to the
/// mission state, health, rewards or summary. Used by the touch UI regression.
final class NP1160SummaryTestPilot{
    private(set) var finished=false
    private var ticks=0
    private(set) var stressReady=false
    let stress:Bool
    private var lastStressLog=0
    init(stress:Bool=false){self.stress=stress}
    private var input=NPFrameInput()
    enum Failure:Error{case timeout,lost}
    func advance(core:NP1160NativeSession)throws{
        guard !finished else{return}
        for _ in 0..<120{
            let route=try core.campaignRoute()
            if route.summary{
                finished=true
                Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_SUMMARY_REAL_READY ticks=\(self.ticks,privacy:.public) mission=\(route.level,privacy:.public)")
                return
            }
            if route.lost{throw Failure.lost}
            if route.trophy && ticks%120==0{_ = try core.command(.skipCinematic)}
            guard ticks<72000 else{throw Failure.timeout}
            if ticks%12==0{input=try steer(core)}
            var frameInput=input
            // Alternate ordinary fire and rockets using the native flags.
            if ticks%30==0{frameInput.flags |= 2}
            try core.tick(primary:frameInput,secondary:NPFrameInput())
            ticks+=1
        }
        if stress{
            let counts=try stressCounts(core)
            if counts.0>0{
                stressReady=true
                lastStressLog=ticks
                Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_STRESS_READY ticks=\(self.ticks,privacy:.public) items=\(counts.0,privacy:.public) rocks=\(counts.1,privacy:.public) enemies=\(counts.2,privacy:.public)")
            }
        }
        if ticks%2400==0{
            let s=try core.gameState()
            Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_SUMMARY_PILOT ticks=\(self.ticks,privacy:.public) rocks=\(s.rocks,privacy:.public) enemies=\(s.bugs,privacy:.public) lives=\(s.lives,privacy:.public)")
        }
    }
    // Test only: after real gameplay produces loot, use the unmodified
    // display-aligned FrameDriver and ordinary native player input.
    func stressInput(core:NP1160NativeSession)throws->NPFrameInput{
        var result=try steer(core)
        if ticks%60<12{result.flags |= 2}
        return result
    }
    func recordStressTicks(_ count:Int,core:NP1160NativeSession)throws{
        ticks+=count
        if ticks-lastStressLog>=120{
            lastStressLog=ticks
            let counts=try stressCounts(core),state=try core.gameState()
            Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_STRESS_NORMAL_TICKS ticks=\(self.ticks,privacy:.public) items=\(counts.0,privacy:.public) rocks=\(counts.1,privacy:.public) enemies=\(counts.2,privacy:.public) lives=\(state.lives,privacy:.public)")
        }
    }
    private func stressCounts(_ core:NP1160NativeSession)throws->(Int,Int,Int){
        try core.withPresentation(phase:1){_,actors in
            var items=0,rocks=0,enemies=0
            for a in actors{
                if a.matrix_kind==3{items+=1}
                if a.matrix_kind==1{rocks+=1}
                if a.matrix_kind==2 || a.matrix_kind==4{enemies+=1}
            }
            return (items,rocks,enemies)
        }
    }
    private func steer(_ core:NP1160NativeSession)throws->NPFrameInput{
        try core.withPresentation(phase:1){frame,actors in
            let pos=SIMD3(frame.pilot12,frame.pilot13,frame.pilot14)
            let right=SIMD3(frame.right_x,frame.right_y,frame.right_z)
            let up=SIMD3(frame.up_x,frame.up_y,frame.up_z)
            var target:SIMD3<Float>?,best=Float.greatestFiniteMagnitude
            // Relays are separate from regular actor batches.
            try core.withRelayFrame{rows in
                for i in stride(from:0,to:rows.count,by:23){
                    let p=SIMD3(rows[i+12],rows[i+13],rows[i+14]),dist=simd_length(p-pos)
                    if dist<best{best=dist;target=p}
                }
            }
            if target==nil{
                try core.withBossFrame{rows in
                    if rows.count>=16{
                        let p=SIMD3(rows[12],rows[13],rows[14])
                        if p.x.isFinite,p.y.isFinite,p.z.isFinite{target=p;best=simd_length(p-pos)}
                    }
                }
            }
            if target==nil{
                for a in actors where a.matrix_kind==1 || a.matrix_kind==2 || a.matrix_kind==4{
                    let p=SIMD3(a.m12,a.m13,a.m14),dist=simd_length(p-pos)
                    let priority=dist+(a.matrix_kind==1 ? 80:0)
                    if priority<best{best=priority;target=p}
                }
            }
            var result=NPFrameInput();result.flags=1|8
            if let target{
                let d=target-pos,dist=simd_length(d)
                let x=simd_dot(d,right),y = -simd_dot(d,up)
                let magnitude=sqrt(x*x+y*y)
                if magnitude>0.0001{
                    let ax=x/magnitude,ay=y/magnitude
                    result.aim_x=ax;result.aim_y=ay
                    let pace=max(-0.4,min(1,(dist-15)/25))
                    result.move_x=ax*pace-ay*0.18;result.move_y=ay*pace+ax*0.18
                }
            }else{
                let a=Float(ticks)*0.004
                result.aim_x=cos(a);result.aim_y=sin(a);result.move_x=cos(a+0.6);result.move_y=sin(a+0.6)
            }
            return result
        }
    }
}
#endif

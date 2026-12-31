#!/usr/bin/env python3
"""CI-only actual first live native robot and relay packet timings.
Starts with exact accepted Swift100, optional explicit ordinary robot-frame
read during existing combat initialization. No extra live native queries.
"""
from pathlib import Path
import subprocess
expected={
 "ASTEROIDYiOS/NP1160CombatPass.swift":"430dcf8c0cd2a9a0c3c275853b8fede0cf9a46eb",
 "ASTEROIDYiOS/NP1160CampaignHost.swift":"99b227814d079df4dfaacd1d5cee27f944295c90",
 "ASTEROIDYiOS/NP1160StaticGLBMetal.swift":"7d40d5d8e528d7caa9c810568a14bc36bb4400d8",
}
for path,sha in expected.items():assert subprocess.check_output(["git","hash-object",path],text=True).strip()==sha,path
p=Path("ASTEROIDYiOS/NP1160CombatPass.swift");s=p.read_text()
def once(a,b):
 global s
 assert s.count(a)==1,(a[:120],s.count(a));s=s.replace(a,b,1)
once("    private var simulatorTunnelGeneration:Int32?\n","    private var simulatorTunnelGeneration:Int32?\n    private var robotFirstActive98=false\n")
once("        let glb=try NP1160StaticGLBMetal.makePipeline(device:device,format:format)",r'''        #if targetEnvironment(simulator)
        if ProcessInfo.processInfo.environment["NP1160_TEST_ROBOT_PREWARM"]=="1",(1...24).contains(state.level){
            let t=ProcessInfo.processInfo.systemUptime
            try driver.core.withRobotFrame{_ in ()}
            Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_ROBOT_PREWARM mission=\(state.level,privacy:.public) ms=\((ProcessInfo.processInfo.systemUptime-t)*1000,privacy:.public)")
        }
        #endif
        let glb=try NP1160StaticGLBMetal.makePipeline(device:device,format:format)''')
once("        try driver.core.withRelayFrame{rows in\n            for i",r'''        try driver.core.withRelayFrame{rows in
            profile?.mark("native_relay_frame_floats_\(rows.count)")
            for i''')
once("        try driver.core.withRobotFrame{try robotBatch.update($0)}",r'''        profile?.mark("relay_instance_pack")
        #if targetEnvironment(simulator)
        let robotStart98=ProcessInfo.processInfo.systemUptime
        #endif
        try driver.core.withRobotFrame{rows in
            profile?.mark("native_robot_frame_floats_\(rows.count)")
            #if targetEnvironment(simulator)
            if !rows.isEmpty && !robotFirstActive98{
                robotFirstActive98=true
                Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_ROBOT_FIRST_ACTIVE mission=\(frame.level,privacy:.public) floats=\(rows.count,privacy:.public) ms=\((ProcessInfo.processInfo.systemUptime-robotStart98)*1000,privacy:.public)")
            }
            #endif
            try robotBatch.update(rows)
        }
        profile?.mark("robot_frame_unpack")''')
once('profile?.mark("instances_native_robot")','profile?.mark("robot_root_append")')
p.write_text(s)
print("STAGE98 simulator-only diagnostic source application PASS; actual Xcode/Metal test needed")

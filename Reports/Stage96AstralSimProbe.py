#!/usr/bin/env python3
"""CI checkout only. Exact Swift baseline85, existing real native DEV pilot.
Observe actual first boss tick and existing load; never modify game state.
"""
from pathlib import Path
import subprocess
expected={
 "ASTEROIDYiOS/NP1160SummaryTestPilot.swift":"b1b12b75586b42d976a98e934df4ba7503c2195c",
 "ASTEROIDYiOS/NP1160AstralMetal.swift":"e7832f170e50fbbd37818a87accab4998beaea1b",
 "ASTEROIDYiOS/NP1160CampaignHost.swift":"99b227814d079df4dfaacd1d5cee27f944295c90",
 "ASTEROIDYiOS/NP1160CombatPass.swift":"04deeb633ec7b0e16b58b19faf8439f7c9846afc",
 "ASTEROIDYiOS/NP1160StaticGLBMetal.swift":"aab8e0faad1b9572eba63fe7c1704ad721fadb05",
 "W3MenuUITests/NP1160SummaryTouchUITests.swift":"9ec80d68c6b5f9c3842e1c2a78e36e904428630c",
}
for path,sha in expected.items():assert subprocess.check_output(["git","hash-object",path],text=True).strip()==sha,path
def change(path,edits):
 p=Path(path);s=p.read_text()
 for old,new in edits:
  assert s.count(old)==1,(path,old,s.count(old))
  s=s.replace(old,new,1)
 p.write_text(s)
change("ASTEROIDYiOS/NP1160SummaryTestPilot.swift",[
 ("    private var ticks=0","    private var ticks=0\n    private var astralProbeDone=false"),
 ("            try core.tick(primary:frameInput,secondary:NPFrameInput())",r'''            // Sim-only observation, the additional state reads are outside
            // the timed tick and do not write HP, enemies, rewards or route.
            let probe=route.level==20 && !astralProbeDone
            let beforeBoss=probe ? (try core.gameState()).boss_active:0
            let t0=probe ? ProcessInfo.processInfo.systemUptime:0
            try core.tick(primary:frameInput,secondary:NPFrameInput())
            if probe{
                let ms=(ProcessInfo.processInfo.systemUptime-t0)*1000
                let state=try core.gameState()
                if beforeBoss==0,state.boss_active != 0{
                    astralProbeDone=true
                    Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_ASTRAL_SPAWN_PROBE tick=\(self.ticks+1,privacy:.public) time=\(state.time,privacy:.public) ms=\(ms,privacy:.public) hp=\(state.boss_health,privacy:.public) rocks=\(state.rocks,privacy:.public) pickups=\(state.pickups,privacy:.public)")
                }
            }'''),
])
change("ASTEROIDYiOS/NP1160AstralMetal.swift",[
 ("import Foundation\n","import Foundation\nimport OSLog\n"),
 ("    init(device:MTLDevice,core:NP1160NativeSession)throws{","""    init(device:MTLDevice,core:NP1160NativeSession)throws{
        #if targetEnvironment(simulator)
        let loadStart=ProcessInfo.processInfo.systemUptime
        #endif"""),
 ("depth=state\n    }\n    func prepare",r'''depth=state
        #if targetEnvironment(simulator)
        Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_ASTRAL_LOAD_PROBE ms=\((ProcessInfo.processInfo.systemUptime-loadStart)*1000,privacy:.public) mesh=\(self.mesh.length,privacy:.public) indices=\(self.index.length,privacy:.public)")
        #endif
    }
    func prepare'''),
])
p=Path("W3MenuUITests/NP1160SummaryTouchUITests.swift")
s=p.read_text();start=s.index("    func testRealBossServiceCoordinateTouch()throws{");end=s.index("    func testRealMissionSummaryCoordinateTouch()",start)
t=s[start:end].replace("testRealBossServiceCoordinateTouch","testRealAstralServiceCoordinateTouch").replace('coordinateApp(mission:"4",boss:true)','coordinateApp(mission:"20",boss:true)').replace("armed.wait(900)","armed.wait(1200)")
assert t!=s[start:end] and 'mission:"20"' in t
p.write_text(s[:start]+t+s[start:])
print("STAGE96 simulator probe exact source patch application PASS; Xcode actual tests required")

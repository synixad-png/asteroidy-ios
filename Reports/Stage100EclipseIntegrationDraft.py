#!/usr/bin/env python3
"""DRAFT ONLY, must not activate until stage93 real color/depth/Metal gate passes.
Run on the source-local output of exact Stage90+Stage93b generators. Remove
diagnostic render/readback and environment toggles. Keep verified shared
geometry plus original safe fallback for non-main or ineligible presentation.
Native Robot prewarm is a separate stage99 acceptance gate.
"""
from pathlib import Path
import sys
def one(s,a,b):
    assert s.count(a)==1,(a[:120],s.count(a))
    return s.replace(a,b,1)
p=Path("ASTEROIDYiOS/NP1160StaticGLBMetal.swift");s=p.read_text()
# Device and simulator use identical production encode. This file's only
# simulator blocks are the generated stage93 validation features.
assert s.count("#if targetEnvironment(simulator)")==5
a=s.index("    func validateEclipseBatch(")
b=s.index("    #endif",a)
s=s[:a]+s[b:]
import re
s=re.sub(r"(?m)^[ \t]*#if targetEnvironment\(simulator\)\n","",s)
# Every generated inner #endif is indented, unlike the outer source guard.
assert s.count("#endif")==6
s=re.sub(r"(?m)^[ \t]+#endif\n","",s)
assert s.count("#endif")==1 and "#if targetEnvironment(simulator)" not in s
s=s.replace("    // TEST ONLY, opt-in simulator paired render. No production resource duplication.\n",
            "    // Ordered ECLIPSE armor tiles share one immutable vertex/index store.\n")
s=s.replace("EclipseBatchTest","EclipseBatch").replace("eclipseBatchTest","eclipseSharedBatch")
s=s.replace("batchTest","activeEclipseBatch")
s=one(s,"    private var eclipsePaletteMS:Double=0\n","")
s=one(s,"        eclipsePalette=nil;eclipsePaletteMS=0","        eclipsePalette=nil")
s=one(s,"        let start=ProcessInfo.processInfo.systemUptime\n        defer{eclipsePaletteMS=(ProcessInfo.processInfo.systemUptime-start)*1000}\n","")
# Add visible diagnostic for unexpected ineligible model (not a silent fallback).
s=one(s,'do{eclipseSharedBatch=try Self.prepareEclipseSharedBatch(device:device,draws:&result)}',
'''do{
                eclipseSharedBatch=try Self.prepareEclipseSharedBatch(device:device,draws:&result)
                if eclipseSharedBatch==nil{Logger(subsystem:"com.synixad.nebulance",category:"performance").notice("NP1160_ECLIPSE_SHARED_INELIGIBLE: preserved original draws")}
            }''')
p.write_text(s)
p=Path("ASTEROIDYiOS/NP1160CombatPass.swift");s=p.read_text()
s=one(s,'    private let eclipseABEnabled=ProcessInfo.processInfo.environment["NP1160_TEST_ECLIPSE_SHARED_AB"]=="1"\n    private let eclipseMainEnabled=ProcessInfo.processInfo.environment["NP1160_TEST_ECLIPSE_SHARED_MAIN"]=="1"\n    private var eclipseABPairs=0,eclipseABLast:Double=0\n',"")
s=one(s,"""                #if targetEnvironment(simulator)
                let sharedBatch=(self.eclipseABEnabled || self.eclipseMainEnabled) && source == .eclipse && family == .planetSurface
                #else
                let sharedBatch=false
                #endif""","                let sharedBatch=source == .eclipse && family == .planetSurface")
s=one(s,"""                    #if targetEnvironment(simulator)
                    if eclipseABEnabled || eclipseMainEnabled,(13...16).contains(frame.level){
                        planet?.prepareEclipseSharedPalette(arena:arena)
                    }
                    #endif""","""                    if !approach,(13...16).contains(frame.level){
                        planet?.prepareEclipseSharedPalette(arena:arena)
                    }""")
s=one(s,"""                    #if targetEnvironment(simulator)
                    var eclipseAB: (() throws -> Void)?
                    #endif
""","")
s=one(s,"""                        #if targetEnvironment(simulator)
                        let mainBatch=eclipseMainEnabled && !approach && (13...16).contains(frame.level)
                        #else
                        let mainBatch=false
                        #endif""","                        let mainBatch = !approach && (13...16).contains(frame.level)")
a=s.index("                        #if targetEnvironment(simulator)\n                        if eclipseABEnabled,")
b=s.index("                        #endif\n",a)+len("                        #endif\n")
s=s[:a]+s[b:]
s=one(s,"""                    #if targetEnvironment(simulator)
                    if let eclipseAB{try eclipseAB();profile?.mark("eclipse_validation_extra")}
                    #endif
""","")
# Passive simulator-only proof of actual main path, never used to alter
# rendering or touch. It emits once after the main combat batch is encoded.
s=one(s,"    private var simulatorTunnelGeneration:Int32?\n",
      "    private var simulatorTunnelGeneration:Int32?\n    private var simulatorEclipseReleaseReported=false\n")
s=one(s,"""                        if n==0{throw Failure.missingVariant(Int(frame.level))}
                        if morphTrailPercent>0{""",r'''                        if n==0{throw Failure.missingVariant(Int(frame.level))}
                        #if targetEnvironment(simulator)
                        if mainBatch && !simulatorEclipseReleaseReported{
                            simulatorEclipseReleaseReported=true
                            Logger(subsystem:"com.synixad.nebulance",category:"verification").notice("NP1160_ECLIPSE_RELEASE_MAIN mission=\(frame.level,privacy:.public) draws=\(n,privacy:.public)")
                        }
                        #endif
                        if morphTrailPercent>0{''')
if "--robot99-accepted" in sys.argv:
    s=one(s,"        let glb=try NP1160StaticGLBMetal.makePipeline(device:device,format:format)",
'''        // Original native rig parse is ready before first live robot packet.
        // Ordinary getter prepares only source missions admitting a robot.
        if (1...24).contains(state.level){try driver.core.withRobotFrame{_ in ()}}
        let glb=try NP1160StaticGLBMetal.makePipeline(device:device,format:format)''')
p.write_text(s)
p=Path("ASTEROIDYiOS/NP1160StaticGLB.metal")
s=p.read_text();s=one(s,"// Generated test-only shader from exact authoritative source.","// Ordered armor-tile palette over the original shared shader bodies.");p.write_text(s)
for path in ("NP1160StaticGLBMetal.swift","NP1160CombatPass.swift","NP1160StaticGLB.metal"):
    s=(p.parent/path).read_text()
    assert not any(word in s for word in ("NP1160_TEST_ECLIPSE", "validateEclipseBatch", "eclipseAB", "eclipsePaletteMS", "NP1160_ECLIPSE_SHARED_AB")),path
print("Isolated release candidate generation PASS (NOT a real Xcode/Metal test).")

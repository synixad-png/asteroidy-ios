#!/usr/bin/env python3
"""CI-only AETHER relay native getter / pack / upload phase split.
Run from an unmodified verified simulator checkout. No extra native queries.
"""
from pathlib import Path
import subprocess
expected={
 "ASTEROIDYiOS/NP1160CombatPass.swift":"04deeb633ec7b0e16b58b19faf8439f7c9846afc",
 "ASTEROIDYiOS/NP1160StaticGLBMetal.swift":"aab8e0faad1b9572eba63fe7c1704ad721fadb05",
 "ASTEROIDYiOS/NP1160CampaignHost.swift":"99b227814d079df4dfaacd1d5cee27f944295c90",
 "ASTEROIDYiOS/NP1160RelayFXMetal.swift":"8b0ed6f933e4f9a3b4e3dee28f2732db2a99854c",
}
for path,sha in expected.items():
 assert subprocess.check_output(["git","hash-object",path],text=True).strip()==sha,path
def change(path,edits):
 p=Path(path);s=p.read_text()
 for old,new in edits:
  assert s.count(old)==1,(path,old,s.count(old))
  s=s.replace(old,new,1)
 p.write_text(s)
change("ASTEROIDYiOS/NP1160RelayFXMetal.swift",[
 ("arena:CarbonisFXStreamingBuffers568)throws{","arena:CarbonisFXStreamingBuffers568,profile:NP1160RenderPassProfiler.Sample?=nil)throws{"),
 ("packed.append(contentsOf:rows);ranges[-1]=0..<packed.count",
  'profile?.mark("aether_relay_native_floats_\\(rows.count)")\n            packed.append(contentsOf:rows);ranges[-1]=0..<packed.count\n            profile?.mark("aether_relay_pack")'),
 ("if !packed.isEmpty{\n            guard let stream=arena.upload(packed,as:.relayFXRows)",
  'profile?.mark("aether_relay_reflection")\n        if !packed.isEmpty{\n            guard let stream=arena.upload(packed,as:.relayFXRows)'),
 ("guard let stream=arena.upload(packed,as:.relayFXRows) else{throw Failure.metal};buffer=stream\n        }",
  'guard let stream=arena.upload(packed,as:.relayFXRows) else{throw Failure.metal};buffer=stream\n        }\n        profile?.mark("aether_relay_upload")'),
])
change("ASTEROIDYiOS/NP1160CombatPass.swift",[
 ("try relayFX.prepare(core:driver.core,matrices:matrices,plans:planar?.plans ?? [],arena:arena)",
  "try relayFX.prepare(core:driver.core,matrices:matrices,plans:planar?.plans ?? [],arena:arena,profile:profile)"),
 ('profile?.mark("fx_relay")','profile?.mark("aether_relay_end")'),
])
print("STAGE92 exact source hash checks passed; diagnostic markers only")

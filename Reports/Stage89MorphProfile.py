#!/usr/bin/env python3
"""Stage89 test-only phase split, applied in CI checkout (not production)."""
from pathlib import Path
import subprocess
expected={
 "ASTEROIDYiOS/NP1160CombatPass.swift":"04deeb633ec7b0e16b58b19faf8439f7c9846afc",
 "ASTEROIDYiOS/NP1160StaticGLBMetal.swift":"aab8e0faad1b9572eba63fe7c1704ad721fadb05",
 "ASTEROIDYiOS/NP1160CampaignHost.swift":"99b227814d079df4dfaacd1d5cee27f944295c90",
 "ASTEROIDYiOS/NP1160BurrowMetal.swift":"cec035f31b9ae62942bd8e9ccb1f7a0bffd97929",
}
for p,sha in expected.items():
 assert subprocess.check_output(["git","hash-object",p],text=True).strip()==sha,p
def change(path, edits):
 p=Path(path);s=p.read_text()
 for old,new in edits:
  assert s.count(old)==1,(path,old,s.count(old))
  s=s.replace(old,new,1)
 p.write_text(s)
change("ASTEROIDYiOS/NP1160BurrowMetal.swift",[
 ("func prepare(core:NP1160NativeSession,arena:CarbonisFXStreamingBuffers568)throws{",
  "func prepare(core:NP1160NativeSession,arena:CarbonisFXStreamingBuffers568,profile:NP1160RenderPassProfiler.Sample?=nil)throws{"),
 ("guard !rows.isEmpty else{return}\n            header.append(contentsOf:rows.prefix(32));pose.append(contentsOf:rows[32..<338])",
  'guard !rows.isEmpty else{profile?.mark("burrow_native_idle");return}\n            profile?.mark("burrow_native_active_floats_\\(rows.count)")\n            header.append(contentsOf:rows.prefix(32));pose.append(contentsOf:rows[32..<338])\n            profile?.mark("burrow_copy_header_pose")'),
 ("if buffer==nil{throw Failure.metal}\n            }\n        }",
  'if buffer==nil{throw Failure.metal}\n            }\n            profile?.mark("burrow_rock_upload")\n        }'),
])
change("ASTEROIDYiOS/NP1160CombatPass.swift",[
 ("try burrow.prepare(core:driver.core,arena:arena)",
  "try burrow.prepare(core:driver.core,arena:arena,profile:profile)"),
 ('profile?.mark(burrow.pose.isEmpty ? "instances_burrow_idle" : "instances_burrow_packet")',
  'profile?.mark("burrow_root_append")'),
 ("try vortex?.prepare(core:driver.core)\n                    try searchlight?.prepare(core:driver.core)",
  'try vortex?.prepare(core:driver.core)\n                    profile?.mark("fx_vortex_native")\n                    try searchlight?.prepare(core:driver.core)\n                    profile?.mark("fx_searchlight_native")'),
])
print("STAGE89 exact source hash checks passed; diagnostic markers only")

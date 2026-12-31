#!/usr/bin/env python3
"""No invented timings: require real committed renderer and active relay rows.
Pair by mission, relay float count (nearest count bin), post-loot only.
"""
import re,sys,statistics
from pathlib import Path
def extract(path,mission):
 s=Path(path).read_text()
 if "NP1160_FIRST_GPU_COMPLETE status=4 error=nil" not in s or "NP1160_STRESS_NORMAL_TICKS" not in s:return [],0
 ready=False; phases=[]; windows=0
 for line in s.splitlines():
  if "NP1160_STRESS_READY" in line:ready=True
  if not ready:continue
  if f"NP1160_PHASE mission={mission} " in line:
   m=re.search(r"aether_relay_native_floats_(\d+)=([0-9.]+)",line)
   if m and int(m[1])>0 and all(k+"=" in line for k in ("aether_relay_pack","aether_relay_reflection","aether_relay_upload","aether_relay_end")):
    phases.append((int(m[1]),float(m[2])))
  if f"NP1160_PERF mission={mission} " in line:
   f=re.search(r"\bframes=(\d+)",line);p=re.search(r"\bpickup_before=(\d+)",line)
   if f and p and int(f[1])>=10 and int(p[1])>0:windows+=1
 return phases,windows
if sys.argv[1]=="--summary":
 root=Path(sys.argv[2])
 for m in range(21,25):
  rows={}
  for v in ("baseline","candidate"):
   path=root/f"stress-{m}-{v}.log"
   x,w=extract(path,m) if path.exists() else ([],0)
   rows[v]=x
   print(f"M{m} {v} samples={len(x)} windows={w} raw={x}")
  # Exact payload sizes only: summarize shared work sizes without pretending
  # same camera/tick/geometry. No result if categories don't overlap.
  both=set(a for a,_ in rows["baseline"])&set(a for a,_ in rows["candidate"])
  for n in sorted(both):
   b=[v for count,v in rows["baseline"] if count==n];c=[v for count,v in rows["candidate"] if count==n]
   print(f"M{m} rows={n} baseline_n={len(b)} candidate_n={len(c)} medians_ms={statistics.median(b):.3f}/{statistics.median(c):.3f}")
else:
 p,w=extract(sys.argv[1],int(sys.argv[2]))
 raise SystemExit(0 if len(p)>=4 and w>=2 else 1)

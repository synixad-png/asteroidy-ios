#!/usr/bin/env python3
"""Real renderer probes; first-live packet and same-payload steady phase.
No overall physical-device or FPS claims from the simulator.
"""
import re,sys,statistics
from pathlib import Path
missions=[3,5,9,13,16,17,21]
def extract(path,mission):
 s=Path(path).read_text()
 if "NP1160_FIRST_GPU_COMPLETE status=4 error=nil" not in s or "NP1160_STRESS_NORMAL_TICKS" not in s:return [],[],0,False
 robots=[];relays=[];windows=0;ready=False
 preload=bool(re.search(rf"NP1160_ROBOT_PREWARM mission={mission} ms=",s))
 for line in s.splitlines():
  if "NP1160_STRESS_READY" in line:ready=True
  m=re.search(rf"NP1160_ROBOT_FIRST_ACTIVE mission={mission} floats=(\d+) ms=([\d.]+)",line)
  if m and int(m[1])>4:robots.append((int(m[1]),float(m[2])))
  if not ready:continue
  if f"NP1160_PHASE mission={mission} " in line:
   m=re.search(r"native_relay_frame_floats_(\d+)=([0-9.]+)",line)
   if m and int(m[1])>0 and "relay_instance_pack=" in line:relays.append((int(m[1]),float(m[2])))
  if f"NP1160_PERF mission={mission} " in line:
   f=re.search(r"\bframes=(\d+)",line);p=re.search(r"\bpickup_before=(\d+)",line)
   if f and p and int(f[1])>=10 and int(p[1])>0:windows+=1
 return robots,relays,windows,preload
if sys.argv[1]=="--summary":
 root=Path(sys.argv[2])
 for m in missions:
  rows={}
  for v in ("baseline","candidate"):
   path=root/f"stress-{m}-{v}.log"
   x,y,w,p=extract(path,m) if path.exists() else ([],[],0,False)
   rows[v]=y
   print(f"M{m} {v} first_robot={x} relay_samples={len(y)} windows={w} prewarm={p} relay_raw={y}")
  both=set(a for a,_ in rows["baseline"])&set(a for a,_ in rows["candidate"])
  for n in sorted(both):
   b=[v for count,v in rows["baseline"] if count==n];c=[v for count,v in rows["candidate"] if count==n]
   print(f"M{m} relay_floats={n} baseline_n={len(b)} candidate_n={len(c)} medians_ms={statistics.median(b):.3f}/{statistics.median(c):.3f}")
else:
 mission=int(sys.argv[2]);candidate=sys.argv[3]=="candidate"
 r,y,w,p=extract(sys.argv[1],mission)
 raise SystemExit(0 if r and w>=2 and p==candidate and (mission not in (13,16) or len(y)>=4) else 1)

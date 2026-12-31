#!/usr/bin/env python3
"""Read genuine completed stage92 simulator logs only, no synthetic samples.
Original stage92 gate measured native RelayFX; actual RelayFrame/Robot prep
is an aggregate instances_native_robot phase. Report it separately, aligned
only by mission and relay FX payload float count, NOT identical game state.
"""
import re,sys,statistics
from pathlib import Path
p=Path(sys.argv[1])
def parse(f,m):
    t=f.read_text(errors="replace") if f.exists() else ""
    if not ("NP1160_FIRST_GPU_COMPLETE status=4 error=nil" in t and "NP1160_STRESS_NORMAL_TICKS" in t):return []
    ready=False;out=[]
    for row in t.splitlines():
        if "NP1160_STRESS_READY" in row:ready=True
        if not ready or f"NP1160_PHASE mission={m} " not in row:continue
        match=re.search(r"cpu_ms\{([^}]*)\}",row)
        if not match:continue
        fields={k:float(v) for k,v in re.findall(r"([a-zA-Z0-9_]+)=([\d.]+)",match[1])}
        keys=[k for k in fields if k.startswith("aether_relay_native_floats_")]
        if len(keys)!=1:continue
        k=keys[0];n=int(k.rsplit("_",1)[1])
        if n>0 and "instances_native_robot" in fields:
            out.append((n,fields["instances_native_robot"],fields[k],
                        fields.get("fx_relay",0),sum(fields.values())))
    return out
for m in range(21,25):
    rows={v:parse(p/f"stress-{m}-{v}.log",m) for v in ("baseline","candidate")}
    print("M",m,"counts",{v:len(x) for v,x in rows.items()})
    shared=set(x[0] for x in rows["baseline"])&set(x[0] for x in rows["candidate"])
    for n in sorted(shared):
        matches={v:[x[1:] for x in l if x[0]==n] for v,l in rows.items()}
        for name,i in [("instances_native_robot",0),("native_relay_fx",1),("sum_profile_cpu",3)]:
            b=[r[i] for r in matches["baseline"]]; c=[r[i] for r in matches["candidate"]]
            print(f"M{m} payload={n} phase={name} n={len(b)}/{len(c)} median_ms={statistics.median(b):.3f}/{statistics.median(c):.3f} base_raw={b} candidate_raw={c}")

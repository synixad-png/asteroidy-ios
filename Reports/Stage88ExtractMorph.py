import json,struct,numpy as np,sys
from pathlib import Path
src=Path(sys.argv[1] if len(sys.argv)>1 else 'four_spheres_morph760.glb').read_bytes()
sz=struct.unpack_from('<I',src,12)[0]
g=json.loads(src[20:20+sz]); b=memoryview(src)[28+sz:]
def acc(i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];assert a['componentType']==5126 and not a.get('sparse')
 w={'SCALAR':1,'VEC3':3}[a['type']];assert v.get('byteStride',4*w)==4*w
 return np.frombuffer(b,dtype='<f4',count=a['count']*w,offset=v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,w).copy()
channels=[]
for anim in g['animations']:
 for ch in anim['channels']:
  if ch['target']['path']!='weights':continue
  node=g['nodes'][ch['target']['node']];mesh=g['meshes'][node['mesh']];s=anim['samplers'][ch['sampler']]
  assert s.get('interpolation','LINEAR')=='LINEAR'
  t=acc(s['input']).ravel()
  for p in mesh['primitives']:
   assert 'indices' not in p and len(p['targets'])>0
   base=acc(p['attributes']['POSITION']);d=np.stack([acc(x['POSITION']) for x in p['targets']]);w=acc(s['output']).reshape(len(t),len(d))
   bw=np.array(node.get('weights',mesh.get('weights',[0]*len(d))),dtype='<f4')
   assert len(base)%3==0 and len(bw)==len(d) and np.all(np.diff(t)>0)
   channels.append((ch['target']['node'],base,d,t,w,bw))
with open('morph.bin','wb') as f:
 f.write(struct.pack('<I',len(channels)))
 for id,base,d,t,w,bw in channels:
  f.write(struct.pack('<4I',id,len(base),len(d),len(t)))
  for v in [base,d,t,w,bw]:f.write(np.asarray(v,dtype='<f4').tobytes())
print('nodes',len(channels),'vertices',sum(len(x[1]) for x in channels),'keys',sum(len(x[3]) for x in channels))

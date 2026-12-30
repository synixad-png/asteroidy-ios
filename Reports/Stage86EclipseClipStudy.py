"""Original source GLB geometry culling study. No game code changed."""
import zipfile,struct,json,collections,numpy as np,sys
from scipy.spatial.transform import Rotation,Slerp
z=zipfile.ZipFile(sys.argv[1]);b=z.read('Shared/assets/planets/eclipse_armor812.glb')
l,t=struct.unpack_from('<II',b,12);j=json.loads(b[20:20+l]);n,t=struct.unpack_from('<II',b,20+l);blob=b[28+l:28+l+n]
def acc(i):
 a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];ct={5126:np.float32,5125:np.uint32,5123:np.uint16,5121:np.uint8,5122:np.int16,5120:np.int8}[a['componentType']];d={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];stride=v.get('byteStride',np.dtype(ct).itemsize*d);off=v.get('byteOffset',0)+a.get('byteOffset',0)
 return np.ndarray((a['count'],d),dtype=ct,buffer=blob,offset=off,strides=(stride,np.dtype(ct).itemsize)).copy()
nodes=j['nodes'];draws=[]
for i,node in enumerate(nodes):
 if 'mesh' in node:
  for p in j['meshes'][node['mesh']]['primitives']:
   assert not p.get('targets') and p.get('mode',4)==4
   pos=acc(p['attributes']['POSITION']).astype(np.float32);lo=pos.min(0);hi=pos.max(0);c=(lo+hi)*.5;r=np.linalg.norm(hi-c)+.002
   draws.append((i,pos,c,r))
ani=j['animations'][0];ch={}
for c in ani['channels']:
 sm=ani['samplers'][c['sampler']];a=acc(sm['input']).ravel();o=acc(sm['output']);path=c['target']['path'];assert sm.get('interpolation','LINEAR') in ('LINEAR','STEP');ch[c['target']['node'],path]=(a,o,sm.get('interpolation','LINEAR'))
end=max(x[0][-1] for x in ch.values());parents={child:i for i,node in enumerate(nodes) for child in node.get('children',[])}
def pose(t):
 local=[]
 for i,node in enumerate(nodes):
  if 'matrix' in node:local.append(np.array(node['matrix'],np.float32).reshape(4,4).T);continue
  vals={}
  for k,default in [('translation',[0,0,0]),('rotation',[0,0,0,1]),('scale',[1,1,1])]:
   v=np.array(node.get(k,default))
   if (i,k) in ch:
    times,out,typ=ch[i,k];tc=np.clip(t,times[0],times[-1]);idx=np.clip(np.searchsorted(times,tc,side='right')-1,0,len(times)-1)
    if typ=='STEP' or idx==len(times)-1:v=out[idx]
    else:
     f=(tc-times[idx])/(times[idx+1]-times[idx])
     if k=='rotation':v=Slerp([0,1],Rotation.from_quat(out[idx:idx+2]))([f]).as_quat()[0]
     else:v=out[idx]*(1-f)+out[idx+1]*f
   vals[k]=v
  m=np.eye(4,dtype=np.float32);m[:3,:3]=Rotation.from_quat(vals['rotation']).as_matrix()*vals['scale'];m[:3,3]=vals['translation'];local.append(m)
 done={}
 def world(i):
  if i not in done:done[i]=world(parents[i])@local[i] if i in parents else local[i]
  return done[i]
 return [world(i) for i in range(len(nodes))]
rng=np.random.default_rng(1160);total=culled=vertices=0;counts=[];nearCounts=[]
for t in np.linspace(0,end,12):
 m=pose(t);worldpos=[(pos@m[i][:3,:3].T)+m[i][:3,3] for i,pos,c,r in draws];boxlo=np.min([p.min(0) for p in worldpos],axis=0);boxhi=np.max([p.max(0) for p in worldpos],axis=0);center=(boxlo+boxhi)*.5;radius=max(np.linalg.norm(p-center,axis=1).max() for p in worldpos);model=np.eye(4,dtype=np.float32);model[:3,:3]*=100/radius;model[:3,3]=-center*100/radius
 for aspect in [4/3,19.5/9]:
  for dist in [108,125,155,200,300]:
   for _ in range(3):
    d=rng.normal(size=3);d/=np.linalg.norm(d);eye=d*dist;right=np.cross([0,1,0],d);right/=np.linalg.norm(right);up=np.cross(d,right);view=np.eye(4,dtype=np.float32);view[:3,:3]=np.array([right,up,d]);view[:3,3]=-view[:3,:3]@eye
    # source vertical focal 2, test both screen aspects. Side clip only.
    projection=np.zeros((4,4),dtype=np.float32);projection[0,0]=2/aspect;projection[1,1]=2;projection[2,2]=1600/(.4-1600);projection[2,3]=.4*1600/(.4-1600);projection[3,2]=-1
    clip=projection@view@model;count=0
    for i,pos,c,r in draws:
     a=clip@m[i];planes=np.array([a[3]+a[0],a[3]-a[0],a[3]+a[1],a[3]-a[1]],np.float32)
     value=planes[:,:3]@c+planes[:,3];support=r*np.linalg.norm(planes[:,:3],axis=1)
     magnitude=np.abs(planes[:,:3])@np.abs(c)+np.abs(planes[:,3])+support
     reject=np.flatnonzero(value+support < -np.maximum(0.1,magnitude*.002))
     total+=1
     if len(reject):
      # Independent staged shader-equivalent transforms in f32; every vertex
      # must lie fully outside at least the particular rejected clip plane.
      vp=np.c_[pos,np.ones(len(pos),np.float32)]@m[i].T@model.T@view.T@projection.T
      vals=np.array([vp[:,3]+vp[:,0],vp[:,3]-vp[:,0],vp[:,3]+vp[:,1],vp[:,3]-vp[:,1]])
      assert all(np.max(vals[q])<0 for q in reject), (t,i,reject)
      count+=1;culled+=1;vertices+=len(pos)
    counts.append(count)
    if dist<=155:nearCounts.append(count)
print('Source GLB draw count',len(draws),'morph targets',0,'animation duration',end,'representative culling views',len(counts),'checked draw cases',total,'rejected cases',culled,'verified actual source vertices outside',vertices)
print('Mean rejected',np.mean(counts),'median',np.median(counts),'min',min(counts),'max',max(counts),'close-eye median',np.median(nearCounts),'false reject 0')

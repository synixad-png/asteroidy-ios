"""Audit exact ordered batching of source ECLIPSE GLB. No game code."""
import zipfile,json,struct,itertools,collections,hashlib,sys
import numpy as np
z=zipfile.ZipFile(sys.argv[1]);b=z.read('Shared/assets/planets/eclipse_armor812.glb')
print('GLB SHA256',hashlib.sha256(b).hexdigest())
l=struct.unpack_from('<I',b,12)[0];g=json.loads(b[20:20+l]);blob=memoryview(b)[28+l:]
def acc(i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];ct={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1',5122:'<i2',5120:'i1'}[a['componentType']]
 d={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']];sz=np.dtype(ct).itemsize
 assert not a.get('sparse')
 arr=np.ndarray((a['count'],d),dtype=ct,buffer=blob,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',sz*d),sz)).copy()
 if a.get('normalized',False):
  info=np.iinfo(arr.dtype);arr=np.maximum(arr.astype(np.float32)/np.float32(info.max),-1.0 if info.min<0 else 0.0)
 return arr
draws=[]
def visit(i):
 n=g['nodes'][i];assert 'skin' not in n
 if 'mesh'in n:
  for p in g['meshes'][n['mesh']]['primitives']:
   assert not p.get('targets') and p.get('mode',4)==4
   mi=p.get('material',-1);m=g['materials'][mi];assert m.get('alphaMode','OPAQUE')=='OPAQUE'
   pbr=m.get('pbrMetallicRoughness',{})
   maps=tuple(x.get('index',-1) for x in [pbr.get('baseColorTexture',{}),pbr.get('metallicRoughnessTexture',{}),m.get('normalTexture',{}),m.get('occlusionTexture',{}),m.get('emissiveTexture',{})])
   a=p['attributes'];pos=acc(a['POSITION']).astype('<f4');nverts=len(pos)
   normal=acc(a['NORMAL']).astype('<f4') if 'NORMAL'in a else np.tile(np.array([0,1,0],dtype='<f4'),(nverts,1))
   uv=acc(a['TEXCOORD_0']).astype('<f4') if 'TEXCOORD_0'in a else np.zeros((nverts,2),dtype='<f4')
   v=np.ascontiguousarray(np.concatenate([pos,normal,uv],axis=1),dtype='<f4')
   ix=acc(p['indices']).ravel().astype('<u4') if 'indices'in p else np.arange(nverts,dtype='<u4')
   assert len(ix)%3==0 and np.all(ix<nverts)
   draws.append((i,mi,maps,m.get('doubleSided',False),v,ix))
 for child in n.get('children',[]):visit(child)
for i in g['scenes'][g.get('scene',0)]['nodes']:visit(i)
groups=[list(gr) for key,gr in itertools.groupby(draws,lambda a:a[2:4])]
basehash=hashlib.sha256();batchhash=hashlib.sha256()
# Original and merged streams: one canonical record per indexed vertex,
# including authored node and material identity. All source vertex math
# stays in shader; no transforms baked into geometry.
dt=np.dtype([('v','<f4',(8,)),('node','<u4'),('mat','<u4')])
def records(v,node,mat):
 r=np.empty(len(v),dtype=dt);r['v']=v;r['node']=node;r['mat']=mat;return r
for i,mi,maps,sided,v,ix in draws:basehash.update(records(v[ix],i,mi).tobytes())
basebytes=0;mergedbytes=0;vertices=indices=0
for number,gr in enumerate(groups):
 v=np.concatenate([x[4] for x in gr]);nodes=np.concatenate([np.full(len(x[4]),x[0],dtype='<u4') for x in gr]);mats=np.concatenate([np.full(len(x[4]),x[1],dtype='<u4') for x in gr]);offset=0;ii=[]
 for i,mi,maps,sided,verts,ix in gr:
  ii.append(ix+offset);offset+=len(verts)
  basebytes+=verts.nbytes+len(ix)*(2 if len(verts)<=65536 else 4)
 ix=np.concatenate(ii)
 batchhash.update(records(v[ix],nodes[ix],mats[ix]).tobytes())
 vertices+=len(v);indices+=len(ix)
 indexbytes=len(ix)*(2 if len(v)<=65536 else 4)
 # Proposed one UInt16 palette address per vertex plus original 8 floats.
 mergedbytes+=v.nbytes+indexbytes+len(v)*2
 print('group',number,'texture+state',gr[0][2:4],'draws',len(gr),'vertices',len(v),'indices',len(ix),'indexBytes',indexbytes)
print('draws',len(draws),'runs',len(groups),'unique_nodes',len({x[0] for x in draws}),'vertices',vertices,'triangle_indices',indices)
print('base vertex+index bytes',basebytes,'merged incl. uint16 slot bytes',mergedbytes,'increment',mergedbytes-basebytes)
print('original ordered vertex stream SHA256',basehash.hexdigest())
print('merged ordered vertex stream SHA256',batchhash.hexdigest())
assert basehash.digest()==batchhash.digest()
print('PASS: identical index-ordered authored vertex/node/material records')

"""Lossless GLB source topology grouping before the Godot GLTF import.
Run after blender_crew.py. Input is authored GLB, output is a separate path.
The Compatibility renderer multiplies vertex colours in display space: encode
linear material factors back to sRGB for this Godot-specific palette asset.
Only group primitives within one joint-local mesh with identical material
properties except opaque baseColor. Preserve order within each group.
"""
import copy,json,struct,sys
from pathlib import Path
import numpy as np
def batch(src,dst,renderer="compat"):
 assert renderer in ("compat","linear")
 raw=Path(src).read_bytes(); size=struct.unpack_from('<I',raw,12)[0]; j=json.loads(raw[20:20+size])
 original=raw[28+size:]; blob=bytearray()
 views=j.pop('bufferViews'); acc=j.pop('accessors')
 j['accessors']=[]; j['bufferViews']=[]
 def read(k):
  a=acc[k];v=views[a['bufferView']];assert 'byteStride' not in v and not a.get('sparse')
  t={5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']];n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
  return np.frombuffer(original,t,a['count']*n,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,n)
 def put(x,indices=False,bounds=False):
  x=np.ascontiguousarray(x);blob.extend(b'\0'*(-len(blob)%4));o=len(blob);blob.extend(x.tobytes());v=len(j['bufferViews']);j['bufferViews'].append(dict(buffer=0,byteOffset=o,byteLength=x.nbytes,target=34963 if indices else 34962))
  a=dict(bufferView=v,count=len(x),componentType={'f':5126,'u':5123 if x.itemsize==2 else 5125}[x.dtype.kind],type={1:'SCALAR',2:'VEC2',3:'VEC3',4:'VEC4'}[x.shape[1]])
  if bounds:a.update(min=x.min(axis=0).tolist(),max=x.max(axis=0).tolist())
  i=len(j['accessors']);j['accessors'].append(a);return i
 palettes={}
 for mesh in j['meshes']:
  groups={}
  for p in mesh['primitives']:
   assert set(p)=={'material','indices','attributes'} and set(p['attributes'])=={'POSITION','NORMAL','TEXCOORD_0'}
   material=copy.deepcopy(j['materials'][p['material']]);material.pop('name'); assert material.get('alphaMode','OPAQUE')=='OPAQUE'
   col=material['pbrMetallicRoughness'].pop('baseColorFactor');assert col[3]==1
   key=json.dumps(material,sort_keys=True);groups.setdefault(key,[]).append((p,col))
  new=[]
  for key,parts in groups.items():
   attrs={};cnt=0;inds=[];mat=parts[0][0]['material']
   for p,col in parts:
    for name,i in p['attributes'].items():attrs.setdefault(name,[]).append(read(i))
    n=len(attrs['POSITION'][-1]);inds.append(read(p['indices']).astype(np.uint32)+cnt);cnt+=n
    if len(parts)>1:
     rgba=[12.92*c if c<=.0031308 else 1.055*c**(1/2.4)-.055 for c in col[:3]]+[col[3]] if renderer=="compat" else col
     attrs.setdefault('COLOR_0',[]).append(np.tile(np.array(rgba,'<f4'),(n,1)))
   if len(parts)>1:
    if key not in palettes:
     m=json.loads(key);m['name']='Joint palette '+str(len(palettes));palettes[key]=len(j['materials']);j['materials'].append(m)
    mat=palettes[key]
   new.append(dict(material=mat,indices=put(np.concatenate(inds).astype('<u2' if cnt<65536 else '<u4'),True),attributes={name:put(np.concatenate(a),bounds=name=='POSITION') for name,a in attrs.items()}))
  mesh['primitives']=new
 blob.extend(b'\0'*(-len(blob)%4));j['buffers']=[{'byteLength':len(blob)}];js=bytearray(json.dumps(j,separators=(',',':')).encode());js.extend(b' '*(-len(js)%4))
 Path(dst).write_bytes(struct.pack('<III',0x46546c67,2,28+len(js)+len(blob))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(blob),b'BIN\0')+blob)
if __name__=='__main__':batch(*sys.argv[1:])

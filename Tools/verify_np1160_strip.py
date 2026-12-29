#!/usr/bin/env python3
"""Compare loadable Mach-O section addresses/size/content before/after strip."""
import hashlib,struct,sys
def read(p):
 b=open(p,'rb').read()
 assert struct.unpack_from('<I',b)[0]==0xfeedfacf and struct.unpack_from('<I',b,4)[0]==0x0100000c
 n=struct.unpack_from('<I',b,16)[0];o=32;sects={}
 for _ in range(n):
  cmd,size=struct.unpack_from('<II',b,o)
  if cmd==0x19:
   name=b[o+8:o+24].rstrip(b'\0').decode()
   _,_,_,_,_,_,ns,_=struct.unpack_from('<QQQQiiII',b,o+24)
   for j in range(ns):
    s=o+72+j*80;sect=b[s:s+16].rstrip(b'\0').decode();addr,sz,off=struct.unpack_from('<QQI',b,s+32)
    if off>0 and sz>0:sects[(name,sect)]=(addr,sz,hashlib.sha256(b[off:off+sz]).hexdigest())
  o+=size
 return len(b),sects
a,sa=read(sys.argv[1]);b,sb=read(sys.argv[2])
assert sa==sb, "loadable code/data section changed"
print("STRIP_LOADABLE_SECTIONS_PASS",len(sa),"before",a,"after",b,"saved",a-b)

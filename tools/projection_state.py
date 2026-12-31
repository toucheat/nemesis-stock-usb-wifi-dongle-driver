# SPDX-License-Identifier: GPL-2.0-only
"""Generate Dalvik 035 bytecode for projection_state using the Python standard library."""
from struct import pack,unpack_from
import zlib,hashlib,zipfile
def u(n):
 return bytes([n]) if n<128 else bytes([128|(n&127)])+u(n>>7)
def H(*n):return pack('<'+'H'*len(n),*n)
def I(*n):return pack('<'+'I'*len(n),*n)
obj='Ljava/lang/Object;'; cl='Ljava/lang/Class;'; st='Ljava/lang/String;'; app='Landroid/app/ActivityThread;'; method='Ljava/lang/reflect/Method;'
ctx='Landroid/content/Context;'; pp='Landroid/phoneprojection/PPManager;'; main='LProjectionState;'; sy='Ljava/lang/System;'; ps='Ljava/io/PrintStream;'; lo='Landroid/os/Looper;'
methods=[
(main,'main','V',('['+st,)),(lo,'prepareMainLooper','V',()),(app,'systemMain',app,()),(obj,'getClass',cl,()),(cl,'getMethod',method,(st,'['+cl)),(method,'invoke',obj,(obj,'['+obj)),(ctx,'getSystemService',obj,(st,)),(pp,'getAAConnectedBTAddress',st,()),(pp,'getCPConnectedBTAddress',st,()),(ps,'println','V',(st,)),(sy,'exit','V',('I',))]
def short(t):return 'L' if t[0]=='[' else t[0]
def sig(p):return ''.join(short(t) for t in [p[0],*p[1]])
types=sorted({sy,ps,*[t for a,n,r,b in methods for t in (a,r,*b)]})
strings=sorted(set(types+['getSystemContext','phoneprojection','out','PPSTATE']+[n for a,n,r,b in methods]+[sig((r,b)) for a,n,r,b in methods]))
S=strings.index;T=types.index
protos=sorted(set((r,b) for a,n,r,b in methods))
args=sorted(set(b for r,b in protos if b))
ms=sorted(methods,key=lambda m:(T(m[0]),S(m[1]),protos.index(m[2:])))
def mid(i):return ms.index(methods[i])
s0=112;t0=s0+4*len(strings);p0=t0+4*len(types);f0=p0+12*len(protos);m0=f0+8;c0=m0+8*len(ms);d0=c0+32
buf=bytearray(d0)
def align():
 while len(buf)%4:buf.append(0)
def add(x):
 o=len(buf);buf.extend(x);return o
lists={}
for a in args:
 align();lists[a]=add(I(len(a))+H(*map(T,a)))
so=[add(u(len(s))+s.encode()+b'\0') for s in strings]
code=[]
def op(*v):code.extend(v)
def call(i,*regs):
 op((0x71 if i in (1,2,10) else 0x6e)|(len(regs)<<12),mid(i),sum(r<<(4*j) for j,r in enumerate(regs)))
def result(r):op(0x0c|(r<<8))
call(1);call(2);result(0);call(3,0);result(1)
op(0x021a,S('getSystemContext'),0x0312,0x3423,T('['+cl))
call(4,1,2,4);result(1);op(0x3423,T('['+obj));call(5,1,0,4);result(0)
op(0x001f,T(ctx),0x021a,S('phoneprojection'));call(6,0,2);result(0);op(0x001f,T(pp))
call(7,0);result(1);call(8,0);result(2)
op(0x0462,0,0x001a,S('PPSTATE'));call(9,4,0);call(9,4,1);call(9,4,2);call(9,4,0);call(10,3);op(0x0e)
align();co=add(H(6,1,3,0)+I(0,len(code))+H(*code))
cd=add(bytes([0,0,1,0])+u(mid(0))+u(9)+u(co))
align();mo=len(buf)
items=[(0,1,0),(1,len(strings),s0),(2,len(types),t0),(3,len(protos),p0),(4,1,f0),(5,len(ms),m0),(6,1,c0),(0x1001,len(args),d0),(0x2002,len(so),so[0]),(0x2001,1,co),(0x2000,1,cd),(0x1000,1,mo)]
add(I(len(items))+b''.join(H(k,0)+I(n,o) for k,n,o in items))
buf[:8]=b'dex\n035\0'
buf[32:112]=I(len(buf),112,0x12345678,0,0,mo,len(strings),s0,len(types),t0,len(protos),p0,1,f0,len(ms),m0,1,c0,len(buf)-d0,d0)
buf[s0:t0]=I(*so);buf[t0:p0]=I(*map(S,types))
buf[p0:f0]=b''.join(I(S(sig((r,a))),T(r),lists.get(a,0)) for r,a in protos)
buf[f0:m0]=H(T(sy),T(ps))+I(S('out'))
buf[m0:c0]=b''.join(H(T(a),protos.index((r,b)))+I(S(n)) for a,n,r,b in ms)
buf[c0:d0]=I(T(main),0x11,T(obj),0,0xffffffff,0,cd,0)
buf[12:32]=hashlib.sha1(buf[32:]).digest();buf[8:12]=I(zlib.adler32(buf[12:]))
assert unpack_from('<I',buf,32)[0]==len(buf)
DEX = bytes(buf)

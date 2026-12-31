# SPDX-License-Identifier: GPL-2.0-only
"""Generate Dalvik 035 bytecode for bt_check using the Python standard library."""
from struct import pack,unpack_from
import zlib,hashlib,zipfile
def u(n):
 return bytes([n]) if n<128 else bytes([128|(n&127)])+u(n>>7)
def H(*n):return pack('<'+'H'*len(n),*n)
def I(*n):return pack('<'+'I'*len(n),*n)
obj='Ljava/lang/Object;'; cl='Ljava/lang/Class;'; st='Ljava/lang/String;'; app='Landroid/app/ActivityThread;'; method='Ljava/lang/reflect/Method;'
ctx='Landroid/content/Context;'; pp='Landroid/phoneprojection/PPManager;'; main='LProjectionState;'; sy='Ljava/lang/System;'; ps='Ljava/io/PrintStream;'; lo='Landroid/os/Looper;'
main='LBtCheck;'
ad='Landroid/bluetooth/BluetoothAdapter;'; dev='Landroid/bluetooth/BluetoothDevice;'; devices='Ljava/util/Set;'
methods=[(main,'main','V',('['+st,)),(lo,'prepareMainLooper','V',()),(ad,'getDefaultAdapter',ad,()),(ad,'getRemoteDevice',dev,(st,)),(dev,'getBondState','I',()),(ad,'getBondedDevices',devices,()),(devices,'size','I',()),(ps,'println','V',('I',)),(ps,'println','V',(st,)),(obj,'getClass',cl,()),(sy,'exit','V',('I',)),(cl,'getMethod',method,(st,'['+cl)),(method,'invoke',obj,(obj,'['+obj)),(ps,'println','V',(obj,)),(ps,'flush','V',())]
def short(t):return 'L' if t[0]=='[' else t[0]
def sig(p):return ''.join(short(t) for t in [p[0],*p[1]])
types=sorted({sy,ps,*[t for a,n,r,b in methods for t in (a,r,*b)]})
strings=sorted(set(types+['isConnected','out','BTSTATE']+[n for a,n,r,b in methods]+[sig((r,b)) for a,n,r,b in methods]))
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
 op((0x71 if i in (1,2,10) else 0x72 if i==6 else 0x6e)|(len(regs)<<12),mid(i),sum(r<<(4*j) for j,r in enumerate(regs)))
def result(r):op(0x0c|(r<<8))
call(1);call(2);result(0)
op(0x0312,0x0146,0x0305)
call(3,0,1);result(1)
call(4,1);op(0x020a)
call(5,0);result(0);call(6,0);op(0x000a)
op(0x0462,0,0x051a,S('BTSTATE'))
call(8,4,5);call(7,4,2);call(7,4,0);call(14,4)
# Use per-device state where the vendor framework implements it.
start_try=len(code);call(9,1);result(0);op(0x021a,S('isConnected'),0x3523,T('['+cl))
call(11,0,2,5);result(0);op(0x3523,T('['+obj));call(12,0,1,5);result(0)
call(13,4,0);end_try=len(code);call(10,3);op(0x0e)
handler=len(code);op(0x000d);call(10,3);op(0x0e)

align();co=add(H(6,1,3,1)+I(0,len(code))+H(*code)+(H(0) if len(code)%2 else b"")+I(start_try)+H(end_try-start_try,1)+u(1)+u(0)+u(handler))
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

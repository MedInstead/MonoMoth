"""Bone-cursor in white: same shapes, color taken out and brightened. white.py <in> <out>"""
import os,struct,sys,shutil
import numpy as np
src,dst=sys.argv[1:3]; os.makedirs(dst+'/cursors',exist_ok=True)
for f in os.listdir(src+'/cursors'):
    p,q=f'{src}/cursors/{f}',f'{dst}/cursors/{f}'
    if os.path.lexists(q): os.unlink(q)
    if os.path.islink(p): os.symlink(os.readlink(p),q); continue
    b=bytearray(open(p,'rb').read())
    if b[:4]!=b'Xcur': continue
    for i in range(struct.unpack('<I',b[12:16])[0]):
        t,_,o=struct.unpack('<3I',b[16+12*i:28+12*i])
        if t!=0xFFFD0002: continue
        w,h=struct.unpack('<2I',b[o+16:o+24]); a=np.frombuffer(bytes(b[o+36:o+36+w*h*4]),'u1').reshape(-1,4).astype(float); al=np.maximum(a[:,3:],1)
        g=(a[:,:3]/al)@np.array([.114,.587,.299]); g=np.clip(g*1.22,0,1)[:,None]*a[:,3:]
        b[o+36:o+36+w*h*4]=np.hstack([g.repeat(3,1),a[:,3:]]).round().astype('u1').tobytes()
    open(q,'wb').write(b)
open(dst+'/index.theme','w').write('[Icon Theme]\nName=Bone White\nComment=Bone-cursor by darkeye90 (CC BY-SA), color removed\nExample=left_ptr\n')

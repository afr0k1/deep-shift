"""Bake original seamless lava crust structure. No retail image inputs.

All fields live on a torus. Two offset cellular fields supply main plate
boundaries and broken internal seams. Per-plate density and cooled inclusions
let the material keep a readable outline at the normal camera distance.
"""
from pathlib import Path
import numpy as np
from scipy.ndimage import gaussian_filter
from PIL import Image

def bake(path):
    size=384; rng=np.random.default_rng(41397)
    y,x=(np.indices((size,size),dtype=float)+0.5)/size
    def field(scale):
        v=gaussian_filter(rng.normal(size=x.shape),scale,mode="wrap")
        return (v-v.mean())/v.std()
    dx=.024*field(21)+.007*field(6)+.0023*field(1.7)
    dy=.020*field(20)+.006*field(6)+.0020*field(1.8)
    def plates(n,px,py):
        u=(px%1)*n; v=(py%1)*n
        tx=np.floor(u).astype(int); ty=np.floor(v).astype(int)
        seeds=.09+.82*rng.random((n,n,2)); temp=rng.random((n,n))
        ds=[]; items=[]
        for j in (-1,0,1):
            for i in (-1,0,1):
                a=(tx+i)%n; b=(ty+j)%n
                d=((tx+i+seeds[b,a,0]-u)**2+(ty+j+seeds[b,a,1]-v)**2)**.5
                ds.append(d);items.append(temp[b,a])
        ds=np.stack(ds); ids=np.argmin(ds,axis=0)
        t=np.take_along_axis(np.stack(items),ids[None],axis=0)[0]
        nearest=np.partition(ds,1,axis=0)
        return nearest[1]-nearest[0],t
    edge,cell=plates(7,x+dx,y+dy)
    hair,_=plates(13,x-.4*dy+.28,y+.5*dx+.15)
    pore=.46+.14*field(3.2)+.04*field(.9)
    pix=np.stack([edge*1.35,hair*1.6,.18+cell*.65+.045*field(17),pore],axis=-1)
    Image.fromarray(np.uint8(np.clip(pix,0,1)*255+.5)).save(path)
if __name__=="__main__":
    bake(Path(__file__).resolve().parents[1]/"game/visual/lava_rafts.png")

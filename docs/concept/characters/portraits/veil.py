import cv2,numpy as np,sys
src,cut,out=sys.argv[1:4]; rects=eval(sys.argv[4])
o=cv2.imread(src); c=cv2.imread(cut,cv2.IMREAD_UNCHANGED)
lab=cv2.cvtColor(o,cv2.COLOR_BGR2LAB).astype(np.float32)
bgv=np.median(np.concatenate([lab[:10].reshape(-1,3),lab[:,:10].reshape(-1,3)]),0)
d=np.linalg.norm(lab-bgv,axis=2)
bgbgr=cv2.cvtColor(np.uint8([[bgv]]),cv2.COLOR_LAB2BGR)[0,0].astype(np.float32)
for y0,y1,x0,x1 in rects:
    sd=d[y0:y1,x0:x1]; a=np.clip((sd-4)/40,0,1)
    cur=c[y0:y1,x0:x1,3].astype(np.float32)/255
    sel=sd<44
    na=np.where(sel,np.minimum(cur,np.maximum(a,0.0)),cur)
    # decontaminate: C = (O - (1-a)*bg)/a
    O=o[y0:y1,x0:x1].astype(np.float32); A=np.maximum(na,0.05)[...,None]
    col=np.clip((O-(1-A)*bgbgr)/A,0,255)
    blk=c[y0:y1,x0:x1]
    blk[sel,:3]=col[sel].astype(np.uint8); blk[...,3]=(na*255).astype(np.uint8)
cv2.imwrite(out,c)

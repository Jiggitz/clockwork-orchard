import cv2,numpy as np,glob,os
B='color-backup/'
def labst(im):
    a=im[:,:,3]>200; lab=cv2.cvtColor(im[:,:,:3],cv2.COLOR_BGR2LAB).astype(np.float32)
    return lab,[(lab[:,:,c][a].mean(),lab[:,:,c][a].std()) for c in range(3)]
def apply(im,s,t):
    lab,_=labst(im)
    for c in range(3):
        m,sd=s[c]; tm,tsd=t[c]; lab[:,:,c]=(lab[:,:,c]-m)*np.clip(tsd/sd,0.8,1.25)+tm
    out=im.copy(); out[:,:,:3]=cv2.cvtColor(np.clip(lab,0,255).astype(np.uint8),cv2.COLOR_LAB2BGR); return out
names=[os.path.basename(f)[:-16] for f in glob.glob(B+'*-transparent.png')]
for ch in ['ottilie','pim','marrow','bell','bram','hesk','wren','aldous']:
    ns=[n for n in names if n==ch or n.startswith(ch+'-')]
    ims={n:cv2.imread(B+n+'-transparent.png',cv2.IMREAD_UNCHANGED) for n in ns}
    sts={n:labst(ims[n])[1] for n in ns}
    tgt=[(np.median([sts[n][c][0] for n in ns]),np.median([sts[n][c][1] for n in ns])) for c in range(3)]
    for n in ns: cv2.imwrite('balanced/'+n+'-transparent.png',apply(ims[n],sts[n],tgt))

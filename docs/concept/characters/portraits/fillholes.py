import cv2,numpy as np,sys
src,cut,out=sys.argv[1:4]; rects=eval(sys.argv[4])
o=cv2.imread(src); c=cv2.imread(cut,cv2.IMREAD_UNCHANGED); a=c[:,:,3]
m=(a>128).astype(np.uint8); h,w=m.shape
inv=np.pad((1-m)*255,1,constant_values=255).astype(np.uint8); mask=np.zeros((h+4,w+4),np.uint8)
cv2.floodFill(inv,mask,(0,0),0); holes=inv[1:-1,1:-1]>0
sel=np.zeros_like(holes)
for (y0,y1,x0,x1) in rects: sel[y0:y1,x0:x1]=True
fix=holes&sel
fix=cv2.dilate(fix.astype(np.uint8),np.ones((3,3),np.uint8))>0
fix&=sel
c[fix,3]=255; c[fix,:3]=o[fix]
cv2.imwrite(out,c); print(int(fix.sum()))

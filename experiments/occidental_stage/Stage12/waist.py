"""Return ease over the vest and waistband without disturbing the elbow fit."""
from wool import *
p=np.memmap(BASE/'wool.bin',dtype='<f4',mode='r+',shape=(211,len(v),3))
for i in range(86):
    b=frames[i][1]
    distance=np.minimum(norm(p[i]-b[1]),norm(p[i]-b[5]))
    weight=(1.-arm)*f(.11,.224,a)*(1.-f(.057,.165,np.abs(z)))
    weight*=f(.80,.943,y)*(1.-f(1.04,1.23,y))
    weight*=f(.124,.196,distance)*(1.-f(58,86,i))
    p[i,:,0:1]+=side*.053*weight
p.flush()

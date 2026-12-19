"""Ease the lower sleeve around the cotton while both hands reach the lapels."""
from wool import *
data=np.memmap(BASE/'wool.bin',dtype='f',mode='r+',shape=(211,len(v),3))
for i in range(6,72):
    p=data[i]
    for j in (1,5):
        e,w=frames[i][1][j:j+2]
        t=unit(w-e)
        dist=dot(p-e,t)
        radial=p-e-t*dist
        right_half=right if j==1 else ~right
        area=f(.10,.14,dist)*(1.-f(.219,.264,dist))*arm*right_half
        area*=f(6,22,i)*(1.-f(58,72,i))
        ease=.011+.006*np.sin(37.*y+9.*z+3.*x)
        p+=area*ease*unit(radial)
    assert np.isfinite(p).all()
data.flush()

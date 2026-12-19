"""Keep sleeve clearance after fairing without snapping to an independent pose."""
from shrug import *
def close(data):
    poses=list(range(7))+list(range(61,107))
    cages={i:solids(i,True) for i in poses}
    frozen=data.copy()
    for iteration in range(3):
        initial=data.copy()
        for i in poses:
            outside(data[i],cages[i],2)
            separate(data[i],cages[i],3)
        # Propagate only the contact displacement. The surrounding crease
        # anticipates a collision without changing unrelated panel motion.
        if iteration<2:
            shift=data-initial
            for first,last in [(0,10),(58,110)]:
                field=smooth(shift[first:last],1.28)
                data[first:last]=initial[first:last]+field*1.13
    print('Maximum adjustment (mm)',round(norm(data[58:110]-frozen[58:110]).max()*1000,1))
    return data
if __name__=='__main__':
    pts=np.fromfile(BASE/'work/fair.bin',dtype='<f4').reshape(shape)
    pts=close(pts)
    stats(pts)
    assert np.isfinite(pts).all()
    pts.tofile(BASE/'wool.bin')

"""Summarize the stored frame audits and compare changes of vertex motion."""
from motion import *
from csv import reader
def report(name,cache):
    count=np.loadtxt(BASE/(name+'.csv'),skiprows=1,dtype=int,delimiter=',')
    assert np.array_equal(count[:,0],np.arange(211))
    contacts=count[:,1:].reshape(-1,3,6)
    p=np.memmap(cache,dtype='<f4',mode='r',shape=(211,len(v),3))
    # Evaluate the same central frames in both streams. A constant-speed
    # path has zero second difference, even if it covers a long distance.
    change=norm(np.diff(p[51:117],n=2,axis=0))[:,:,0]*1000
    print(name, 'largest change of vertex step in mm',change.max().round(2))
    for title,columns in [('shoulder',[1,2]),('elbow',[3,4]),('all sampled regions',[1,2,3,4]),('whole garment',[0])]:
        hits=contacts[:,:,columns].sum(axis=(1,2))
        print(title,'frames:',np.count_nonzero(hits),'triangle pairs:',hits.sum())
    print('Shoulders per layer, shirt / skin / vest:',np.count_nonzero(contacts[:,:,1:3].sum(axis=2),axis=0))
    print('Elbows per layer, shirt / skin / vest:',np.count_nonzero(contacts[:,:,3:5].sum(axis=2),axis=0))
if __name__=='__main__':
    report('before',BASE.parent/'Stage12'/'wool.bin')
    report('after',BASE/'wool.bin')

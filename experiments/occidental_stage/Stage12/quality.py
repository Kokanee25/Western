from wool import *
data=np.memmap(BASE/'wool.bin',dtype='<f4',mode='r',shape=(211,len(v),3))
for start,end in [(0,18),(18,56),(56,90),(90,115),(115,150),(150,175),(175,211)]:
    take=data[start:end]
    edges_now=norm(take[:,use[A]]-take[:,use[B]])
    accel=norm(np.diff(take,n=2,axis=0))[:,:,0]
    peak=np.unravel_index(accel.argmax(),accel.shape)
    print(start,end,'edge mm',np.round(np.percentile(edges_now,[95,99,100])*1000,1),'accel mm',np.round(np.percentile(accel,[95,99,99.9,100])*1000,1),'peak frame',start+peak[0]+1, 'vert',peak[1])

import sys
sys.argv.append("after")
exec(open("contacts.py").read().split('    bodies=')[0].replace('    pts=', '''    pts=''').replace('    x=read(); y=read(); p=read()', '''    x=read(); y=read(); p=read()
    if tick not in [72,112,161,199,244,298,299,300]:continue
    if tick>=298:
        b=tree(pts[1],hands[1][1])
        print(tick,[i for i,j in tree(x,cloth).overlap(b)][:10])
        for shift in [[0,0,-.01],[0,0,-.02],[-.02,0,0],[.02,0,0],[0,-.02,0]]:
            print(shift,len(tree(x,cloth).overlap(tree(pts[1]+shift,hands[1][1]))))
        continue
    i=[72,112,161,199,244].index(tick)
    for k in [0,1]:
        b=tree(pts[k],hands[k][1])
        c=p[i*2+1]
        delta=min((b.find_nearest(v)[3],tuple(np.array(b.find_nearest(v)[0])-v)) for v in y[i*126:(i+1)*126])
        print(tick,k,'nearest loop',np.round(np.array(delta[1])*1000,2),'cap',np.round((np.array(b.find_nearest(c)[0])-c)*1000,2))
    continue'''))
sys.stdout.flush()
os._exit(0)

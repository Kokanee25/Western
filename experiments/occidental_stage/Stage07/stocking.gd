extends RefCounted

# A roll measured along the posed leg. Stations are in metres from the welt.
var knee:float
var heel:float
var length_m:float
var pull=0.
var snag=0.
var toe_clear=0.
var grip_lift=0.

func fit_leg(fit,total):
	knee=fit.lengths.thigh_l-fit.garter
	heel=knee+fit.lengths.shin_l
	length_m=total

func tension(turn,lift,catch_heel):
	pull=lift
	snag=catch_heel
	toe_clear=smoothstep(length_m-.118,length_m,turn)
	grip_lift=.016*lift+.013*smoothstep(.0,.058,turn)+.012*snag

func crease_at(turn,skew,a):
	# The instep leads while the underside stays on the heel.
	var early=.012*pull*(1.-smoothstep(.012,.065,turn))
	var catch_up=.027*snag
	var bias=cos(a)
	var lead=skew*(bias-.06)+early*(.5+.5*bias)+catch_up*(.42*bias-.58)
	return clampf(turn+lead,0.,length_m)

func vertex(mesh,i,j,write):
	var d=mesh.step*i
	var angle=TAU*j/mesh.M
	var crease=mesh.flip[j]
	var back=crease-d
	var bend=.012
	var folded=smoothstep(-bend,bend,back)*smoothstep(.0,.017,crease)
	var free=maxf(0.,back)
	var pinch=pow(maxf(0.,cos(angle)),6.)
	var tension_side=pow(maxf(.0,cos(angle)),2.)
	var advance=0.
	if free>0.:
		var run=.151*(1.-exp(-crease/.182))*(1.-.17*smoothstep(heel,heel+.140,crease))
		var u=free/crease
		# Folds stay ordered. The welt retains more axial length than
		# the compressed silk underneath, especially along the pull.
		var band=.027*smoothstep(.064,.34,crease)
		var travel=.64*u+.36*(1.-pow(1.-u,2.))
		advance=(run-band)*travel+band*(1.-smoothstep(0.,.041,d))
		advance*=.79+.21*pinch
		advance+=.016*snag*pinch*u
	var s=maxf(d,crease)+mesh.slide+advance
	if absf(back)<bend:
		s+=.25*bend*pow(1.-absf(back)/bend,2.)*smoothstep(0.,bend,crease)
	var f=mesh.frame(s)
	var a=angle+f[4]
	var ca=cos(a)
	var sa=sin(a)
	var x=f[1]
	var y=f[2]
	var radial=x*ca+y*sa
	var r=f[3]
	var at_knee=exp(-pow((crease-knee)/.088,2.))
	var roll=exp(-pow((back-.014)/.013,2.))*smoothstep(.012,.054,crease)
	var loose=smoothstep(.0,.036,free)
	# Broad folds split into finer ones where silk is compressed.
	# Vary the spacing and terminate some ridges along the bias.
	var bias=.29*sin(2.*angle+16.*free)+.14*cos(5.*angle-13.*d)
	var wave=TAU*(free/.105+bias+.21*sin(32.*free+angle))
	var cluster=.5+.5*cos(3.*angle-24.*d+sin(44.*free))
	var large=pow(.5+.5*cos(wave),2.)
	var small=pow(.5+.5*cos(1.91*wave+.74*sin(2.*angle+11.*d)),3.)
	var pleat=lerpf(large,small,.63*cluster)
	var wrinkles=.0024*sin(6.*angle-21.*free)+(.006+.002*at_knee)*pleat
	var tab=pinch*grip_lift*exp(-d/.034)
	var band=1.-smoothstep(.025,.041,d)
	var elastic=.0017*band+.0012*exp(-pow((d-.006)/.004,2.))
	var thickness=elastic+tab+.0053*roll+folded*(.005+loose*(.0022+wrinkles*(1.-.71*tension_side)))
	var cross=x*(r.x+thickness)*ca+y*(r.y+thickness)*sa
	# Keep the fitted toes round. Collapse the unsupported return layer
	# to a folded ribbon as it slides past the toes, narrowing at the pinch.
	var past=s-length_m
	var air=smoothstep(.004,.067,past)
	var drop=clampf(past/.128,0.,1.)
	var width=.012+.026*smoothstep(.0,.067,d)
	var ridges=.0036*sin(3.*a+15.*d)+.0021*cos(5.*a-27.*d)
	var strip=x*ca*width+y*(.006*sa+ridges)
	strip=strip.rotated(y.cross(x).normalized(),.55*sin(9.*d+1.5*toe_clear))
	strip+=Vector3.DOWN*(.013+.017*toe_clear)*sin(PI*drop)
	strip+=radial*tab*.36
	var p=f[0]+cross.lerp(strip,air)
	if write:
		# Color channels carry the fold, density and local tension.
		mesh.colors[i*mesh.M+j]=Color(folded,clampf(roll+.72*pleat*loose,0.,1.),tension_side*pull*band)
		if i==0:mesh.radius_min=minf(mesh.radius_min,p.distance_to(f[0]))
	return p

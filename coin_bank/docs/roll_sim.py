import math, pymunk, itertools, sys
def build(ds, gap_extra, hole_err=0.0, fit=0.25):
    head=26.5+8; hw=2.4
    x=head; holes=[]
    for d in ds:
        sw=d+0.4+3.2+2*fit
        c=x+sw/2; L=d+gap_extra+hole_err
        holes.append((c-L/2,c+L/2)); x+=sw+hw
    return holes, x
def run(d_coin, holes, end_x, tilt=12, mu=0.4, e=0.0, T=8.0, dt=1/4000.):
    sp=pymunk.Space(); a=math.radians(tilt)
    sp.gravity=(9810*math.sin(a), -9810*math.cos(a))
    st=sp.static_body
    segs=[]; xs=[-5]+[v for h in holes for v in h]+[end_x+5]
    # land segments between holes
    prev=-5
    for (a0,a1) in holes:
        segs.append((prev,a0)); prev=a1
    segs.append((prev,end_x+5))
    for (p,q) in segs:
        s=pymunk.Segment(st,(p,0),(q,0),0.02); s.friction=mu; s.elasticity=e; sp.add(s)
    R=d_coin/2; b=pymunk.Body(1,pymunk.moment_for_circle(1,0,R)); b.position=(8,R+0.01)
    c=pymunk.Circle(b,R); c.friction=mu; c.elasticity=e; sp.add(b,c)
    t=0; stuck_t=0
    while t<T:
        sp.step(dt); t+=dt
        x,y=b.position
        if y< -R*0.9:
            # which hole
            for i,(h0,h1) in enumerate(holes):
                if h0-2<=x<=h1+2: return ('fall',i,t)
            return ('fall',-1,t)
        if x>end_x: return ('pass',None,t)
        if abs(b.velocity.x)<2 and abs(b.velocity.y)<2:
            stuck_t+=dt
            if stuck_t>0.5: return ('STUCK',int(sum(1 for h in holes if h[1]<x)),t)
        else: stuck_t=0
    return ('timeout',None,t)
if __name__=='__main__':
    names=['1','50','5','100','10','500']; ds=[20.0,21.0,22.0,22.6,23.5,26.5]
    for ge in (0.3,):
      for mu,e in ((0.3,0.0),(0.5,0.0),(0.4,0.3)):
        holes,endx=build(ds,ge)
        print(f"gap_extra={ge} mu={mu} e={e}")
        for n,d in zip(names,ds):
            print('  ',n.rjust(3),'円',run(d,holes,endx,mu=mu,e=e))

"""Independent expectations for BBL|16 (2026/27, PCs dated 1 Dec 2026), Appendix J.1 and cl. 12.7.
Written from the PDF text, not from the Swift code."""
import math
def ceil_(x): return math.ceil(round(x,9))
def floor_(x): return math.floor(round(x,9))
A,rate=160,4.0
def table1(C,E=0,D=0):
    F=C-(D+E); G=A-F; H=round(G/rate,2); I=ceil_(H/2); K=ceil_(I*rate); return dict(C=C,E=E,F=F,G=G,H=H,I=I,K=K)
def table4(H,Etime,F=0):
    G=max(0,Etime-F); I=floor_(G/rate); J=H-I; return dict(G=G,I=I,J=J,K=ceil_(J*rate))
def finish(overs):   # cl 12.7.1: 84 min full innings; reduced = overs*4 + 3 (12.8.2.6 one-over allowance NOT added)
    return None if overs<10 else (84 if overs>=20 else overs*4+3)
print('T1 BBL  C=30, interval 15->10 gives E=5 :',table1(30,E=5))
print('T1 BBL  C=22 (interval cut to 10, E=5)  :',table1(22,E=5))
print('T1 BBL  C=20 (interval stays 15, E=0)   :',table1(20,0))
print('T4 BBL  H=20 lost 17                    :',table4(20,17))
print('T4 BBL  H=20 lost 17, 5 early-start cr. :',table4(20,17,5))
print('finish times 20/15/10/9 ov:',[finish(o) for o in (20,15,10,9)])

# Appendix N Example 3 (PCs): 2:40pm start, B=40, C=45 (3:20 to 4:05), interval 15->10 so E=5.
n3=table1(45,E=5); print('App N Ex 3 C=45, E=5                   :',n3)
start=14*60+40; first_end=16*60+5+(n3['I']-10)*4; second_start=first_end+10; second_end=second_start+n3['I']*4
hm=lambda m:f"{m//60}:{m%60:02d}"
print('   1st ends',hm(first_end),' 2nd starts',hm(second_start),' finish',hm(second_end))  # 16:25 16:35 17:35
# Latest start, CA BBL Almanac example: 7:40pm, cessation = start+175 = 10:35pm, minus 2x(5x4) + 10 = 50 -> 9:45pm.
cess=19*60+40+175; print('Latest start (7:40pm):',hm(cess-(2*5*4+10)))
# Termination J.1.2: 7:15pm start, cessation 10:10pm, restart 8:59pm. R=71, S=R/4 unrounded vs T.
R=(19*60+15+175)-(20*60+59); S=R/rate; second=floor_(S)
ends=(20*60+59)+10+second*rate
if second<S and ends<19*60+15+175: second+=1
print('Termination R',R,' S',S,' terminated with 18 faced',S<=18,' 2nd innings',second)

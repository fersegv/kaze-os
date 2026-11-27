# Kaze OS — fondo oscuro en grises. Genera wallpaper.svg (python3 wall.py)
import random
random.seed(5)
W,H=3840,2160
HZ=1380
o=[];a=o.append
a(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}">')
a('''<defs>
<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">
 <stop offset="0" stop-color="#070708"/>
 <stop offset="0.55" stop-color="#121214"/>
 <stop offset="0.68" stop-color="#1e1e21"/>
</linearGradient>
<radialGradient id="glow" cx="0.5" cy="0.5" r="0.5">
 <stop offset="0" stop-color="#9a9aa2" stop-opacity="0.16"/>
 <stop offset="0.45" stop-color="#9a9aa2" stop-opacity="0.05"/>
 <stop offset="1" stop-color="#9a9aa2" stop-opacity="0"/>
</radialGradient>
<linearGradient id="moon" x1="0" y1="0" x2="1" y2="1">
 <stop offset="0" stop-color="#5a5a60"/>
 <stop offset="1" stop-color="#2c2c30"/>
</linearGradient>
<linearGradient id="streak" x1="0" y1="0" x2="1" y2="0">
 <stop offset="0" stop-color="#ffffff" stop-opacity="0"/>
 <stop offset="0.5" stop-color="#ffffff" stop-opacity="0.5"/>
 <stop offset="1" stop-color="#ffffff" stop-opacity="0"/>
</linearGradient>
<linearGradient id="fog" x1="0" y1="0" x2="0" y2="1">
 <stop offset="0" stop-color="#2a2a2e" stop-opacity="0"/>
 <stop offset="0.5" stop-color="#2a2a2e" stop-opacity="0.35"/>
 <stop offset="1" stop-color="#2a2a2e" stop-opacity="0"/>
</linearGradient>
<filter id="grain" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency="0.9" numOctaves="2" seed="3"/><feColorMatrix type="saturate" values="0"/></filter>
</defs>''')
a(f'<rect width="{W}" height="{H}" fill="url(#sky)"/>')
for i in range(140):
    x=random.uniform(0,W); y=random.uniform(0,HZ*0.6)
    a(f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{random.choice([1,1.3,1.6,2])}" fill="#ffffff" opacity="{random.uniform(0.05,0.3):.2f}"/>')
mx,my,mr=2780,620,150
a(f'<circle cx="{mx}" cy="{my}" r="{mr*5}" fill="url(#glow)"/>')
a(f'<circle cx="{mx}" cy="{my}" r="{mr}" fill="url(#moon)"/>')
def streak(y,x0,x1,sw,op):
    a(f'<path d="M {x0} {y} C {x0+(x1-x0)*0.35} {y-24} {x0+(x1-x0)*0.7} {y+18} {x1} {y}" fill="none" stroke="url(#streak)" stroke-width="{sw}" stroke-linecap="round" opacity="{op}"/>')
streak(760,-200,2100,4,0.18)
streak(860,700,3000,3,0.12)
streak(1010,1500,4100,3,0.1)
def ridge(base,amp,rough,color,seed,step=40):
    random.seed(seed); pts=[]; yv=base
    for x in range(-step,W+2*step,step):
        yv+=random.uniform(-rough,rough); yv=min(max(yv,base-amp),base+amp*0.3); pts.append((x,yv))
    for _ in range(3):
        pts=[(pts[i][0],(pts[max(i-1,0)][1]+2*pts[i][1]+pts[min(i+1,len(pts)-1)][1])/4) for i in range(len(pts))]
    a('<path d="M -50 '+str(H)+' '+' '.join(f'L {x} {y:.0f}' for x,y in pts)+f' L {W+50} {H} Z" fill="{color}"/>')
ridge(HZ-60,300,80,'#232326',4)
a(f'<rect x="0" y="{HZ-80}" width="{W}" height="260" fill="url(#fog)"/>')
ridge(HZ+70,240,65,'#1a1a1d',12)
a(f'<rect x="0" y="{HZ+60}" width="{W}" height="240" fill="url(#fog)"/>')
ridge(HZ+230,210,55,'#121214',22)
ridge(HZ+420,170,45,'#0a0a0b',35)
a(f'<rect width="{W}" height="{H}" filter="url(#grain)" opacity="0.05"/>')
a('</svg>')
open('wallpaper.svg','w').write('\n'.join(o))

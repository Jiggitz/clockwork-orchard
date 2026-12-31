import math, random, sys
sys.path.insert(0, '/home/user/chars')
from chars2 import page
from face5 import *
from detail6 import *
DEFS4 = """<linearGradient id="hairD" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#4a2c26"/><stop offset=".45" stop-color="#24140f"/><stop offset="1" stop-color="#0c0606"/></linearGradient>
<linearGradient id="hairHiD" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#a06a5a" stop-opacity="0"/><stop offset=".5" stop-color="#b07a6a" stop-opacity=".45"/><stop offset="1" stop-color="#a06a5a" stop-opacity="0"/></linearGradient>
<linearGradient id="plum" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#6a2a40"/><stop offset=".5" stop-color="#4a1a2c"/><stop offset="1" stop-color="#24080f"/></linearGradient>
<linearGradient id="burg" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#4a1420"/><stop offset=".5" stop-color="#7a2434"/><stop offset="1" stop-color="#3a0c16"/></linearGradient>
<pattern id="brocade" width="26" height="26" patternUnits="userSpaceOnUse"><path d="M13,3 C17,9 17,13 13,16 C9,13 9,9 13,3 Z M3,20 q10,-6 20,0" stroke="#e0b070" stroke-opacity=".22" stroke-width="1" fill="none"/></pattern>
<linearGradient id="goldHat" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#8a6418"/><stop offset=".25" stop-color="#f2d27a"/><stop offset=".55" stop-color="#c89a3a"/><stop offset="1" stop-color="#6a4a10"/></linearGradient>
<linearGradient id="goldBrim" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#f7dc8a"/><stop offset="1" stop-color="#8a6418"/></linearGradient>
<radialGradient id="vig" cx=".5" cy=".42" r=".65"><stop offset=".55" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".6"/></radialGradient>
<radialGradient id="spot" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="#8a8690" stop-opacity=".55"/><stop offset="1" stop-color="#8a8690" stop-opacity="0"/></radialGradient>"""
def clock():
    s = '<g opacity=".95"><circle cx="128" cy="540" r="120" fill="#121014" stroke="#2a2630" stroke-width="3"/>'
    for k in range(6):
        s += f'<circle cx="128" cy="540" r="{110-k*12}" fill="none" stroke="#2a2630" stroke-width="1"/>'
    nums = ["XII","I","II","III","IIII","V","VI","VII","VIII","IX","X","XI"]
    for i, n in enumerate(nums):
        a = -math.pi/2 + i*math.pi/6
        s += f'<text x="{128+92*math.cos(a):.0f}" y="{540+92*math.sin(a)+7:.0f}" text-anchor="middle" font-family="Cinzel, serif" font-size="20" fill="#d8d0c0" opacity=".85">{n}</text>'
    s += '<circle cx="128" cy="540" r="30" fill="#2a2a30" stroke="#b8862c" stroke-width="3"/><line x1="128" y1="540" x2="176" y2="500" stroke="#e8c470" stroke-width="4" stroke-linecap="round"/><line x1="128" y1="540" x2="100" y2="590" stroke="#e8c470" stroke-width="3" stroke-linecap="round"/></g>'
    return s
DARKBG = '<ellipse cx="300" cy="300" rx="260" ry="300" fill="url(#spot)"/>' + clock()
def ottilie6(expr="warm"):
    s = DARKBG + bg_detail()
    s += '<g transform="translate(54,24) scale(0.82)">'
    s += '<g transform="translate(0,54)">' + back_hair() + hair_strands() + '</g>'
    # plum brocade jacket with fur collar
    s += '<path d="M30,760 C36,640 110,575 226,552 L374,552 C490,575 564,640 570,760 Z" fill="url(#tealJ)"/>'
    s += '<path d="M30,760 C36,640 110,575 226,552 L374,552 C490,575 564,640 570,760 Z" fill="url(#brocade)"/>'
    for k in range(5):
        s += f'<path d="M{80+k*14},{700-k*16} q18,-10 36,2" stroke="#1a0812" stroke-width="2.4" fill="none" opacity=".6"/><path d="M{520-k*14},{700-k*16} q-18,-10 -36,2" stroke="#1a0812" stroke-width="2.4" fill="none" opacity=".6"/>'
    # skin of upper chest
    s += '<path d="M222,556 C250,600 280,640 300,648 C320,640 350,600 378,556 Z" fill="#f2d2c2"/>'
    s += '<path d="M232,590 C254,598 276,598 292,594 M368,590 C346,598 324,598 308,594" stroke="#c9876a" stroke-width="2.2" fill="none" opacity=".55" stroke-linecap="round"/>'
    s += chest_detail() + neck6()
    s += jacket_detail()
    s += fur()
    # burgundy brocade corset, sweetheart neckline, with gears and gold filigree
    corset = "M188,652 C220,628 262,640 300,662 C338,640 380,628 412,652 L432,760 L168,760 Z"
    s += f'<path d="{corset}" fill="url(#burg)"/><path d="{corset}" fill="url(#brocade)"/>'
    s += '<path d="M188,652 C220,628 262,640 300,662 C338,640 380,628 412,652" stroke="#e8c470" stroke-width="3" fill="none"/>'
    for (fx, fy, sc) in [(230, 690, 1), (370, 690, -1), (300, 720, 1)]:
        s += f'<path d="M{fx},{fy} c{8*sc},-14 {22*sc},-14 {26*sc},0 c{4*sc},14 {-10*sc},20 {-14*sc},8 M{fx},{fy} c{-8*sc},14 {-22*sc},14 {-26*sc},0 M{fx-20},{fy+22} q20,-8 40,0" stroke="#d9b060" stroke-width="1.6" fill="none" opacity=".75"/>'
    def gearc(cx, cy, r, n):
        pts = []
        for i in range(n*4):
            a = 2*math.pi*i/(n*4); rr = r if i % 4 in (1, 2) else r*0.82
            pts.append(f"{cx+rr*math.cos(a):.1f},{cy+rr*math.sin(a):.1f}")
        g = f'<path d="M{" L".join(pts)} Z" fill="url(#plate)" stroke="#5a3a10" stroke-width="1.2"/>'
        g += f'<circle cx="{cx}" cy="{cy}" r="{r*0.55:.1f}" fill="none" stroke="#8a5a18" stroke-width="{r*0.12:.1f}"/>'
        for k in range(4):
            a = k*math.pi/2
            g += f'<line x1="{cx}" y1="{cy}" x2="{cx+r*0.55*math.cos(a):.1f}" y2="{cy+r*0.55*math.sin(a):.1f}" stroke="#8a5a18" stroke-width="{r*0.12:.1f}"/>'
        g += f'<circle cx="{cx}" cy="{cy}" r="{r*0.15:.1f}" fill="#5a3a10"/>'
        return g
    s += corset_detail()
    s += gear_shine() + gearc(222, 676, 20, 10) + gearc(300, 700, 26, 12) + gearc(286, 742, 16, 9) + gearc(380, 672, 15, 8)
    # Ottilie's Pocket Watch on a fine chain (replaces the cameo)
    s += '<path d="M318,560 C330,590 342,606 344,610 M282,560 C270,584 300,604 344,610" stroke="#d9b060" stroke-width="1.6" fill="none" stroke-dasharray="3 1.5"/>'
    s += '<circle cx="344" cy="628" r="21" fill="url(#brassBall)" stroke="#5a3a10" stroke-width="1.5"/><circle cx="344" cy="628" r="15" fill="#f4ecd8" stroke="#8a5a18" stroke-width="1.5"/>'
    s += ''.join(f'<line x1="{344+12*math.cos(a*math.pi/6):.1f}" y1="{628+12*math.sin(a*math.pi/6):.1f}" x2="{344+14*math.cos(a*math.pi/6):.1f}" y2="{628+14*math.sin(a*math.pi/6):.1f}" stroke="#3a2a1a" stroke-width="1.2"/>' for a in range(12))
    s += '<line x1="344" y1="628" x2="344" y2="618" stroke="#2a1a0a" stroke-width="1.6"/><line x1="344" y1="628" x2="351" y2="631" stroke="#2a1a0a" stroke-width="1.4"/><circle cx="344" cy="628" r="1.6" fill="#3fbf9f"/>'
    s += '<rect x="340" y="603" width="8" height="6" rx="2" fill="url(#brassBall)"/><ellipse cx="337" cy="620" rx="5" ry="3" fill="#fff" opacity=".6" transform="rotate(-30 337 620)"/>'
    s += '<g transform="translate(0,54)">' + head(expr) + earrings()
    # gold top hat, tilted, with goggles on the band, black flower and feathers
    s += '<g transform="rotate(14 300 160)">'
    s += '<ellipse cx="300" cy="196" rx="118" ry="26" fill="#2a1a08" opacity=".45" filter="url(#blur5)"/>'
    s += '<ellipse cx="300" cy="186" rx="116" ry="24" fill="url(#goldBrim)" stroke="#6a4a10" stroke-width="2"/>'
    s += '<path d="M238,182 L248,64 C270,54 330,54 352,64 L362,182 C330,196 270,196 238,182 Z" fill="url(#goldHat)" stroke="#6a4a10" stroke-width="2"/>'
    s += '<ellipse cx="300" cy="64" rx="52" ry="11" fill="#f2d27a" stroke="#6a4a10" stroke-width="2"/>'
    s += '<path d="M256,70 C258,110 258,150 254,180" stroke="#fff6c8" stroke-width="6" opacity=".45" fill="none" stroke-linecap="round"/>'
    # band (leather) + goggles
    s += '<path d="M240,150 C270,162 330,162 360,150 L362,178 C330,190 270,190 238,178 Z" fill="url(#leather)"/>'
    s += '<path d="M242,156 C270,168 330,168 358,156" stroke="#e8c088" stroke-width="1.2" stroke-dasharray="4 4" fill="none" opacity=".8"/>'
    for gx in (282, 330):
        s += f'<circle cx="{gx}" cy="166" r="23" fill="url(#brassBall)" stroke="#5a3a10" stroke-width="2"/><circle cx="{gx}" cy="166" r="17" fill="#1a1a1a" stroke="#5a3a10"/><circle cx="{gx}" cy="166" r="13" fill="url(#lens)" opacity=".85"/>'
        s += f'<path d="M{gx-9},{160} A11,11 0 0,1 {gx+2},{154}" stroke="#fff" stroke-width="3" fill="none" opacity=".8" stroke-linecap="round"/>'
        for k in range(10):
            a = k*math.pi/5
            s += f'<circle cx="{gx+20*math.cos(a):.1f}" cy="{166+20*math.sin(a):.1f}" r="1.4" fill="#5a3a10"/>'
    s += '<rect x="300" y="160" width="12" height="10" rx="3" fill="url(#brassBall)"/>'
    s += hat_detail()
    # black feathers + flower on left side of hat
    for k, a in enumerate([-60, -40, -20]):
        s += f'<g transform="rotate({a} 236 150)"><path d="M236,150 C226,110 230,70 244,40 C252,72 250,112 236,150 Z" fill="#141014" stroke="#3a2a3a" stroke-width="1"/><path d="M236,150 C238,110 240,76 244,44" stroke="#5a4a5a" stroke-width="1.2" fill="none"/></g>'
    for k in range(10):
        a = k*math.pi/5
        s += f'<ellipse cx="{232+16*math.cos(a):.1f}" cy="{150+16*math.sin(a):.1f}" rx="14" ry="9" fill="#1a1418" stroke="#4a3a48" stroke-width="1" transform="rotate({math.degrees(a):.0f} {232+16*math.cos(a):.1f} {150+16*math.sin(a):.1f})"/>'
    for k in range(7):
        a = k*2*math.pi/7 + .3
        s += f'<ellipse cx="{232+8*math.cos(a):.1f}" cy="{150+8*math.sin(a):.1f}" rx="9" ry="6" fill="#241c22" stroke="#5a4a58" stroke-width="1" transform="rotate({math.degrees(a):.0f} {232+8*math.cos(a):.1f} {150+8*math.sin(a):.1f})"/>'
    s += '<circle cx="232" cy="150" r="5" fill="#2a6a5a"/><path d="M222,160 C214,190 216,220 210,250" stroke="#141014" stroke-width="2" fill="none"/>'
    s += '</g>'
    s += '</g></g>'
    return s


out = '/home/user/chars/out5/'
import os; os.makedirs(out, exist_ok=True)
def page4(inner, name, sub):
    h = page(inner + '<rect width="600" height="760" fill="url(#vig)"/>', name, sub, ("#5c5862", "#141418"))
    return h.replace("<defs>", "<defs>" + DEFS4 + DEFS5 + '<linearGradient id="tealJ" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#1f5a5a"/><stop offset=".5" stop-color="#123c40"/><stop offset="1" stop-color="#06181c"/></linearGradient>', 1)
open(out+'ottilie-confident.html','w').write(page4(ottilie6("warm"), "Ottilie Vane", "Clockmaker · confident"))
open(out+'ottilie-determined.html','w').write(page4(ottilie6("determined"), "Ottilie Vane", "Clockmaker · determined"))
print("ok")

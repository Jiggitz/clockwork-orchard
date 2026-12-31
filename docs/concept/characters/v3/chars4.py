import math, random, sys
sys.path.insert(0, '/home/user/chars')
from chars2 import page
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
def ottilie4(expr="warm"):
    s = DARKBG
    s += '<g transform="translate(54,24) scale(0.82)">'
    # long back hair: voluminous waves
    s += '<path d="M168,320 C150,210 214,130 300,126 C394,130 452,214 432,330 C446,420 440,520 470,640 L410,660 C380,600 360,560 350,520 L250,520 C238,580 214,640 150,680 C130,600 156,470 168,320 Z" fill="url(#hairD)"/>'
    s += '<path d="M236,400 L364,400 L372,560 L228,560 Z" fill="#1a0c0e"/>'
    # soft wavy locks over left shoulder (filled shapes)
    for k, (x0, w) in enumerate([(176, 34), (204, 30), (226, 24)]):
        d = f"M{x0},300 C{x0-34},360 {x0+18},420 {x0-18},480 C{x0-44},530 {x0},590 {x0-30},650 L{x0-30+w},650 C{x0+w-2},590 {x0+w-40},530 {x0+w-14},480 C{x0+w+20},420 {x0+w-30},360 {x0+w},300 Z"
        s += f'<path d="{d}" fill="url(#hairD)" stroke="#4e1d0b" stroke-width="1" stroke-opacity=".4"/>'
        s += f'<path d="M{x0+w*0.45},304 C{x0-20+w*0.45},362 {x0+22+w*0.45},420 {x0-12+w*0.45},480 C{x0-38+w*0.45},532 {x0+6+w*0.45},590 {x0-22+w*0.45},646" stroke="#9a6a6a" stroke-width="2" fill="none" opacity=".5"/>'
    # strand texture on back hair
    for k in range(9):
        x = 200 + k*26
        s += f'<path d="M{x},200 C{x-14},300 {x+10},400 {x-4},500" stroke="#3e1608" stroke-width="1.6" fill="none" opacity=".3"/>'
    # plum brocade jacket with fur collar
    s += '<path d="M30,760 C36,640 110,575 226,552 L374,552 C490,575 564,640 570,760 Z" fill="url(#plum)"/>'
    s += '<path d="M30,760 C36,640 110,575 226,552 L374,552 C490,575 564,640 570,760 Z" fill="url(#brocade)"/>'
    for k in range(5):
        s += f'<path d="M{80+k*14},{700-k*16} q18,-10 36,2" stroke="#1a0812" stroke-width="2.4" fill="none" opacity=".6"/><path d="M{520-k*14},{700-k*16} q-18,-10 -36,2" stroke="#1a0812" stroke-width="2.4" fill="none" opacity=".6"/>'
    # skin of upper chest
    s += '<path d="M222,556 C250,600 280,640 300,648 C320,640 350,600 378,556 Z" fill="#f0c0a0"/>'
    s += '<path d="M232,590 C254,598 276,598 292,594 M368,590 C346,598 324,598 308,594" stroke="#c9876a" stroke-width="2.2" fill="none" opacity=".55" stroke-linecap="round"/>'
    # fur collar: many soft strokes
    r = random.Random(4)
    for k in range(140):
        t = r.random()
        side = -1 if r.random() < .5 else 1
        bx = 300 + side*(70 + t*130); by = 540 + t*40 + r.uniform(-14, 14)
        ang = r.uniform(-1, 1)
        col = r.choice(["#3a2418", "#4a3020", "#2a180e", "#5a3a26"])
        s += f'<path d="M{bx:.0f},{by:.0f} q{6*ang:.1f},{-10:.0f} {r.uniform(-4,4):.1f},{-r.uniform(14,26):.1f}" stroke="{col}" stroke-width="{r.uniform(3,6):.1f}" stroke-linecap="round" fill="none" opacity=".9"/>'
    s += '<path d="M150,560 C190,540 220,536 236,548 M450,560 C410,540 380,536 364,548" stroke="#6a4a30" stroke-width="2" fill="none" opacity=".5"/>'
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
    s += gearc(222, 676, 20, 10) + gearc(300, 700, 26, 12) + gearc(286, 742, 16, 9) + gearc(380, 672, 15, 8)
    # cameo at neckline
    s += '<path d="M352,566 L346,610" stroke="#1a0a10" stroke-width="3"/>'
    s += '<ellipse cx="344" cy="622" rx="17" ry="21" fill="url(#brassBall)" stroke="#5a3a10" stroke-width="1.5"/><ellipse cx="344" cy="622" rx="12" ry="16" fill="#1a1a22"/>'
    s += '<path d="M340,634 C334,628 336,616 343,612 C348,611 350,614 348,618 C352,620 352,626 349,628 C352,632 348,636 344,636 Z" fill="#f2ece2"/>'
    # neck
    s += '<path d="M270,410 C272,460 266,520 252,560 C280,576 320,576 348,560 C334,520 328,460 330,410 Z" fill="#f2c4a4"/>'
    s += '<path d="M270,420 C285,452 315,452 330,420 L331,446 C315,474 285,474 270,446 Z" fill="#c9876a" opacity=".55"/>'
    s += '<path d="M330,440 C330,490 336,530 348,560 L334,560 C324,530 322,480 330,440 Z" fill="#c9876a" opacity=".38"/>'
    # thin black ribbon choker with small gear
    s += '<path d="M270,478 C286,488 314,488 330,478 L330,486 C314,496 286,496 270,486 Z" fill="#141014"/>'
    # head group with slight tilt
    s += '<g transform="rotate(-4 300 320)">'
    # ears + earrings
    s += '<ellipse cx="392" cy="318" rx="13" ry="22" fill="#dca184"/>'
    pts=[]
    for i in range(32):
        a=2*math.pi*i/32; rr = 10 if i%4 in (1,2) else 8
        pts.append(f"{394+rr*math.cos(a):.1f},{372+rr*math.sin(a):.1f}")
    s += f'<line x1="394" y1="340" x2="394" y2="362" stroke="#e8c470" stroke-width="2"/><path d="M{" L".join(pts)} Z" fill="url(#plate)" stroke="#5a3a10"/><circle cx="394" cy="372" r="4" fill="#3fbf9f"/><path d="M394,380 l0,14" stroke="#e8c470" stroke-width="1.5"/><path d="M390,394 l4,8 l4,-8 Z" fill="#3fbf9f"/>'
    face = "M300,200 C358,200 392,244 392,298 C392,338 378,374 352,404 C334,426 316,440 300,442 C284,440 268,426 250,404 C224,374 208,338 208,298 C208,244 242,200 300,200 Z"
    s += f'<path d="{face}" fill="url(#skin2)"/>'
    s += '<path d="M372,232 C392,262 394,300 388,330 C382,366 366,394 346,416 C324,434 308,442 300,442 C330,426 356,392 368,352 C376,316 378,272 372,232 Z" fill="#c9876a" opacity=".45"/>'
    s += '<path d="M224,348 C238,372 254,388 270,398 C248,392 232,376 224,348 Z" fill="#c9876a" opacity=".38" filter="url(#blur1)"/>'
    s += '<path d="M376,348 C362,372 346,388 330,398 C352,392 368,376 376,348 Z" fill="#b87050" opacity=".42" filter="url(#blur1)"/>'
    s += '<ellipse cx="246" cy="336" rx="22" ry="9" fill="#fff3e6" opacity=".5" filter="url(#blur5)"/><ellipse cx="252" cy="352" rx="24" ry="12" fill="#ef8d84" opacity=".3" filter="url(#blur5)"/><ellipse cx="350" cy="352" rx="22" ry="11" fill="#ef8d84" opacity=".26" filter="url(#blur5)"/>'
    # sleek brows, high arch
    s += '<path d="M226,284 C240,264 266,262 284,274 C266,270 244,274 228,290 Z" fill="#2a1410"/>'
    s += '<path d="M374,282 C360,262 334,260 316,272 C334,268 356,272 372,288 Z" fill="#24120e"/>'
    # eyes: sultry, smoky, winged
    lidd = 5 if expr == "warm" else 3
    for ex, side in ((256, -1), (344, 1)):
        ey = 306
        s += f'<ellipse cx="{ex}" cy="{ey-9}" rx="34" ry="14" fill="#6a3a3a" opacity=".38" filter="url(#blur5)"/>'
        s += f'<ellipse cx="{ex+side*14}" cy="{ey-8}" rx="16" ry="9" fill="#4a2a2a" opacity=".35" filter="url(#blur5)"/>'
        s += f'<path d="M{ex-24},{ey-12} C{ex-10},{ey-26} {ex+12},{ey-26} {ex+26},{ey-14}" stroke="#a8604a" stroke-width="1.6" fill="none" opacity=".7"/>'
        s += f'<path d="M{ex-27},{ey} C{ex-14},{ey-14+lidd} {ex+14},{ey-15+lidd} {ex+27},{ey-3} C{ex+14},{ey+11} {ex-12},{ey+12} {ex-27},{ey} Z" fill="#fbf6ee"/>'
        s += f'<circle cx="{ex+1}" cy="{ey}" r="13" fill="url(#iris)"/>'
        for k in range(16):
            a = k*math.pi/8
            s += f'<line x1="{ex+1+6*math.cos(a):.1f}" y1="{ey+6*math.sin(a):.1f}" x2="{ex+1+12*math.cos(a):.1f}" y2="{ey+12*math.sin(a):.1f}" stroke="#e0c860" stroke-width=".8" opacity=".5"/>'
        s += f'<circle cx="{ex+1}" cy="{ey}" r="13" fill="none" stroke="#14241a" stroke-width="1.8"/><circle cx="{ex+1}" cy="{ey}" r="5.5" fill="#0c0c0a"/>'
        s += f'<circle cx="{ex-4}" cy="{ey-4}" r="3.4" fill="#fff"/><circle cx="{ex+6}" cy="{ey+5}" r="1.5" fill="#fff" opacity=".8"/>'
        # heavy upper lid covering top of iris (sultry)
        s += f'<path d="M{ex-28},{ey+1} C{ex-14},{ey-16} {ex+14},{ey-17} {ex+28},{ey-4} L{ex+28},{ey-4} C{ex+14},{ey-8+lidd} {ex-14},{ey-7+lidd} {ex-28},{ey+1} Z" fill="#e8b294"/>'
        s += f'<path d="M{ex-28},{ey+1} C{ex-14},{ey-8+lidd} {ex+14},{ey-9+lidd} {ex+28},{ey-4}" stroke="#7a4a3a" stroke-width="4" fill="none" opacity=".35" filter="url(#blur1)"/>'
        # lash line + wing
        if side == 1:
            s += f'<path d="M{ex-28},{ey+1} C{ex-14},{ey-9+lidd} {ex+14},{ey-10+lidd} {ex+28},{ey-4} L{ex+40},{ey-14} L{ex+27},{ey} C{ex+14},{ey-5+lidd} {ex-14},{ey-4+lidd} {ex-28},{ey+2} Z" fill="#1e0c06"/>'
        else:
            s += f'<path d="M{ex+28},{ey+1} C{ex+14},{ey-9+lidd} {ex-14},{ey-10+lidd} {ex-28},{ey-4} L{ex-40},{ey-14} L{ex-27},{ey} C{ex-14},{ey-5+lidd} {ex+14},{ey-4+lidd} {ex+28},{ey+2} Z" fill="#1e0c06"/>'
        for k in range(5):
            t = 0.35 + k*0.14
            lx = ex - 24 + t*48 if side == 1 else ex + 24 - t*48
            ly = ey - 5 + lidd*0.6 + abs(t-0.5)*5
            s += f'<path d="M{lx:.1f},{ly:.1f} q{side*2},-5 {side*6},-7" stroke="#1e0c06" stroke-width="1.7" fill="none" stroke-linecap="round"/>'
        s += f'<path d="M{ex-22},{ey+6} C{ex-10},{ey+12} {ex+10},{ey+12} {ex+24},{ey+4}" stroke="#5a2a2a" stroke-width="1.8" fill="none" opacity=".8"/>'
    # nose
    s += '<path d="M304,314 C306,332 312,346 312,354" stroke="#c9876a" stroke-width="3" fill="none" opacity=".5" filter="url(#blur1)"/>'
    s += '<path d="M296,320 C295,332 296,340 297,346" stroke="#fff4ea" stroke-width="3" fill="none" opacity=".65" stroke-linecap="round"/>'
    s += '<path d="M289,356 C293,361 298,361 300,359 C302,361 307,361 311,356" stroke="#a8604a" stroke-width="2" fill="none" stroke-linecap="round"/>'
    # lips: full, deep red, confident smirk
    if expr == "warm":
        upper = "M268,388 C280,378 292,377 300,383 C308,377 322,378 334,386 C320,392 306,393 300,393 C294,393 280,392 268,388 Z"
        lower = "M268,388 C282,393 320,393 334,386 C328,404 314,412 300,412 C286,412 274,404 268,388 Z"
        line = "M266,388 C284,395 318,393 336,384"
    else:
        upper = "M270,390 C282,381 292,380 300,385 C308,380 318,381 330,389 C318,392 306,393 300,393 C294,393 282,392 270,390 Z"
        lower = "M270,390 C284,393 316,393 330,389 C324,404 312,410 300,410 C288,410 276,404 270,390 Z"
        line = "M270,390 C286,393 314,393 330,389"
    s += '<defs><linearGradient id="lip2" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#b8343c"/><stop offset="1" stop-color="#8a1e2a"/></linearGradient></defs>'
    s += f'<path d="{lower}" fill="url(#lip2)"/><path d="{upper}" fill="#a42a34"/>'
    s += f'<path d="{line}" stroke="#4a0e14" stroke-width="2" fill="none" stroke-linecap="round"/>'
    s += '<ellipse cx="304" cy="399" rx="10" ry="3.5" fill="#fff" opacity=".45"/><path d="M290,382 q4,-2 8,0" stroke="#fff" stroke-width="1.5" opacity=".4" fill="none"/>'
    if expr == "warm":
        s += '<path d="M336,380 C340,384 340,388 337,390" stroke="#b07052" stroke-width="1.6" fill="none"/>'
    # beauty mark
    s += '<circle cx="342" cy="372" r="2.4" fill="#5a2a1a"/>'
    # front hair: big side-swept wave over forehead
    s += '<path d="M208,298 C190,214 240,164 312,162 C378,164 418,214 394,300 C390,262 372,236 348,224 C326,250 300,262 270,262 C244,262 222,252 214,236 C210,256 208,276 208,298 Z" fill="url(#hairD)"/>'
    s += '<path d="M214,236 C232,210 262,196 300,198 C326,200 342,212 348,224 C322,244 290,256 262,254 C238,252 222,246 214,236 Z" fill="url(#hairHiD)"/>'
    for k in range(8):
        s += f'<path d="M{218+k*8},{240+k*2} C{240+k*10},{208-k*2} {290+k*6},{196+k} {346-k*2},{222+k}" stroke="#4e1d0b" stroke-width="1.5" fill="none" opacity=".4"/>'
        s += f'<path d="M{222+k*8},{236+k*2} C{244+k*10},{204-k*2} {292+k*6},{192+k} {342-k*2},{218+k}" stroke="#9a6a6a" stroke-width="1.1" fill="none" opacity=".5"/>'
    s += '<path d="M248,204 C276,194 310,196 334,210 C310,214 290,222 270,228 C272,218 264,210 248,204 Z" fill="#dcd2ca" opacity=".5"/>'
    # wave falling past right cheek
    s += '<path d="M392,250 C410,300 400,350 386,390 C396,420 390,450 374,474 C400,452 414,410 410,370 C420,330 412,280 392,250 Z" fill="#1e1012"/>'
    s += '<path d="M396,270 C406,310 400,350 390,384" stroke="#9a6a6a" stroke-width="1.4" fill="none" opacity=".5"/>'
    # curled wisp at left temple
    s += '<path d="M214,256 C198,290 204,326 222,350 C214,330 214,300 226,282" stroke="url(#hairD)" stroke-width="10" fill="none" stroke-linecap="round"/>'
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
    s += '<path d="M210,300 C208,250 234,210 288,200" stroke="#fff0c8" stroke-width="3" fill="none" opacity=".35" filter="url(#blur1)"/>'
    s += '</g></g>'
    return s


out = '/home/user/chars/out3/'
import os; os.makedirs(out, exist_ok=True)
def page4(inner, name, sub):
    h = page(inner + '<rect width="600" height="760" fill="url(#vig)"/>', name, sub, ("#5c5862", "#141418"))
    return h.replace("<defs>", "<defs>" + DEFS4, 1)
open(out+'ottilie-confident.html','w').write(page4(ottilie4("warm"), "Ottilie Vane", "Clockmaker · confident"))
open(out+'ottilie-determined.html','w').write(page4(ottilie4("determined"), "Ottilie Vane", "Clockmaker · determined"))
print("ok")

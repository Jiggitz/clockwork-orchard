import math, random, sys
sys.path.insert(0, '/home/user/chars')
import chars2
from chars2 import page, bokeh

def ottilie(expr="warm"):
    s = bokeh(5)
    s += '<g transform="translate(54,24) scale(0.82)">'
    # long back hair: voluminous waves
    s += '<path d="M168,320 C150,210 214,130 300,126 C394,130 452,214 432,330 C446,420 440,520 470,640 L410,660 C380,600 360,560 350,520 L250,520 C238,580 214,640 150,680 C130,600 156,470 168,320 Z" fill="url(#hair2)"/>'
    s += '<path d="M236,400 L364,400 L372,560 L228,560 Z" fill="#5a2410"/>'
    # soft wavy locks over left shoulder (filled shapes)
    for k, (x0, w) in enumerate([(176, 34), (204, 30), (226, 24)]):
        d = f"M{x0},300 C{x0-34},360 {x0+18},420 {x0-18},480 C{x0-44},530 {x0},590 {x0-30},650 L{x0-30+w},650 C{x0+w-2},590 {x0+w-40},530 {x0+w-14},480 C{x0+w+20},420 {x0+w-30},360 {x0+w},300 Z"
        s += f'<path d="{d}" fill="url(#hair2)" stroke="#4e1d0b" stroke-width="1" stroke-opacity=".4"/>'
        s += f'<path d="M{x0+w*0.45},304 C{x0-20+w*0.45},362 {x0+22+w*0.45},420 {x0-12+w*0.45},480 C{x0-38+w*0.45},532 {x0+6+w*0.45},590 {x0-22+w*0.45},646" stroke="#f6b080" stroke-width="2" fill="none" opacity=".5"/>'
    # strand texture on back hair
    for k in range(9):
        x = 200 + k*26
        s += f'<path d="M{x},200 C{x-14},300 {x+10},400 {x-4},500" stroke="#3e1608" stroke-width="1.6" fill="none" opacity=".3"/>'
    # shoulders & skin of upper chest (modest scoop neckline)
    s += '<path d="M40,760 C46,640 120,580 236,560 L364,560 C480,580 554,640 560,760 Z" fill="#f0c0a0"/>'
    # collarbones
    s += '<path d="M226,594 C250,602 276,600 292,596 M374,594 C350,602 324,600 308,596" stroke="#c9876a" stroke-width="2.4" fill="none" opacity=".6" stroke-linecap="round"/>'
    s += '<path d="M230,600 C252,608 276,606 290,602" stroke="#fff2e6" stroke-width="2" fill="none" opacity=".45"/>'
    # blouse: off-shoulder ruffled sleeves + scoop neckline
    s += '<path d="M40,760 C46,660 96,610 170,596 C200,640 236,660 300,664 C364,660 400,640 430,596 C504,610 554,660 560,760 Z" fill="url(#blouse)"/>'
    for k in range(14):
        x = 172 + k*19.5; y = 598 + math.sin(k/13*math.pi)*66
        s += f'<path d="M{x-10:.0f},{y-4:.0f} q10,14 20,0" fill="#fbf3e2" stroke="#d6c4a0" stroke-width="1.4"/>'
    for k in range(6):
        s += f'<path d="M{70+k*16},{690-k*12} q16,-10 34,0" stroke="#c8b08a" stroke-width="2" fill="none" opacity=".7"/><path d="M{530-k*16},{690-k*12} q-16,-10 -34,0" stroke="#b8a07a" stroke-width="2" fill="none" opacity=".7"/>'
    # fitted corset (teal with brass busk + lacing)
    s += '<path d="M196,680 C230,660 270,668 300,676 C330,668 370,660 404,680 L420,760 L180,760 Z" fill="url(#vest)"/><path d="M196,680 C230,660 270,668 300,676 C330,668 370,660 404,680 L420,760 L180,760 Z" fill="url(#pin)"/>'
    s += '<path d="M196,680 C230,660 270,668 300,676 C330,668 370,660 404,680" stroke="url(#brass)" stroke-width="4" fill="none"/>'
    for x in (250, 350):
        s += f'<path d="M{x},{672 if x==250 else 672} L{x+(8 if x==250 else -8)},760" stroke="#e8c470" stroke-width="1.6" opacity=".6"/>'
    for y in range(690, 760, 16):
        s += f'<rect x="292" y="{y}" width="16" height="8" rx="2" fill="url(#brassBall)" stroke="#5a3a10" stroke-width=".8"/>'
    # neck
    s += '<path d="M270,410 C272,460 266,520 250,566 C280,584 320,584 350,566 C334,520 328,460 330,410 Z" fill="#f2c4a4"/>'
    s += '<path d="M270,420 C285,452 315,452 330,420 L331,446 C315,474 285,474 270,446 Z" fill="#c9876a" opacity=".55"/>'
    s += '<path d="M330,440 C330,490 336,530 350,566 L336,566 C324,530 322,480 330,440 Z" fill="#c9876a" opacity=".38"/>'
    s += '<path d="M276,470 C280,500 278,530 270,556" stroke="#fff2e6" stroke-width="3" fill="none" opacity=".35" filter="url(#blur1)"/>'
    # velvet choker with gear pendant
    s += '<path d="M268,470 C285,482 315,482 332,470 L333,484 C315,496 285,496 267,484 Z" fill="#2a1a2a"/>'
    pts=[]
    for i in range(40):
        a=2*math.pi*i/40; rr = 11 if i%4 in (1,2) else 9
        pts.append(f"{300+rr*math.cos(a):.1f},{502+rr*math.sin(a):.1f}")
    s += f'<line x1="300" y1="490" x2="300" y2="493" stroke="#e8c470" stroke-width="2"/><path d="M{" L".join(pts)} Z" fill="url(#plate)" stroke="#5a3a10"/><circle cx="300" cy="502" r="4.5" fill="#3fbf9f"/><circle cx="299" cy="500" r="1.5" fill="#fff"/>'
    # pocket-watch chain and loupe at corset
    s += '<path d="M206,700 C246,724 300,728 330,712" stroke="#e8c470" stroke-width="2.5" fill="none" stroke-dasharray="4 3"/><circle cx="334" cy="708" r="11" fill="url(#brassBall)" stroke="#5a3a10"/>'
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
    s += '<path d="M226,284 C240,264 266,262 284,274 C266,270 244,274 228,290 Z" fill="#5a2210"/>'
    s += '<path d="M374,282 C360,262 334,260 316,272 C334,268 356,272 372,288 Z" fill="#4e1d0b"/>'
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
    s += '<path d="M208,298 C190,214 240,164 312,162 C378,164 418,214 394,300 C390,262 372,236 348,224 C326,250 300,262 270,262 C244,262 222,252 214,236 C210,256 208,276 208,298 Z" fill="url(#hair2)"/>'
    s += '<path d="M214,236 C232,210 262,196 300,198 C326,200 342,212 348,224 C322,244 290,256 262,254 C238,252 222,246 214,236 Z" fill="url(#hairHi)"/>'
    for k in range(8):
        s += f'<path d="M{218+k*8},{240+k*2} C{240+k*10},{208-k*2} {290+k*6},{196+k} {346-k*2},{222+k}" stroke="#4e1d0b" stroke-width="1.5" fill="none" opacity=".4"/>'
        s += f'<path d="M{222+k*8},{236+k*2} C{244+k*10},{204-k*2} {292+k*6},{192+k} {342-k*2},{218+k}" stroke="#f6b080" stroke-width="1.1" fill="none" opacity=".5"/>'
    s += '<path d="M248,204 C276,194 310,196 334,210 C310,214 290,222 270,228 C272,218 264,210 248,204 Z" fill="#dcd2ca" opacity=".5"/>'
    # wave falling past right cheek
    s += '<path d="M392,250 C410,300 400,350 386,390 C396,420 390,450 374,474 C400,452 414,410 410,370 C420,330 412,280 392,250 Z" fill="#7a3216"/>'
    s += '<path d="M396,270 C406,310 400,350 390,384" stroke="#f6b080" stroke-width="1.4" fill="none" opacity=".5"/>'
    # curled wisp at left temple
    s += '<path d="M214,256 C198,290 204,326 222,350 C214,330 214,300 226,282" stroke="url(#hair2)" stroke-width="10" fill="none" stroke-linecap="round"/>'
    # goggles high on the head
    s += '<path d="M188,206 C232,176 368,176 412,206 L410,222 C366,194 234,194 190,222 Z" fill="url(#leather)"/>'
    s += '<path d="M192,210 C236,184 364,184 408,210" stroke="#e8c088" stroke-width="1.3" fill="none" stroke-dasharray="4 4" opacity=".8"/>'
    for gx in (258, 342):
        gy = 186
        s += f'<circle cx="{gx}" cy="{gy}" r="34" fill="url(#brassBall)" stroke="#5a3a10" stroke-width="2"/><circle cx="{gx}" cy="{gy}" r="28" fill="url(#copper)" stroke="#5a3a10" stroke-width="1.5"/><circle cx="{gx}" cy="{gy}" r="22" fill="url(#lens)"/>'
        s += f'<path d="M{gx-15},{gy-8} A18,18 0 0,1 {gx+2},{gy-19}" stroke="#fff" stroke-width="4" fill="none" opacity=".8" stroke-linecap="round"/><circle cx="{gx+11}" cy="{gy+9}" r="3" fill="#fff" opacity=".6"/>'
        for k in range(12):
            a = k*math.pi/6
            s += f'<circle cx="{gx+31*math.cos(a):.1f}" cy="{gy+31*math.sin(a):.1f}" r="1.6" fill="#5a3a10"/>'
    s += '<rect x="288" y="178" width="24" height="14" rx="5" fill="url(#brassBall)" stroke="#5a3a10"/>'
    # gear hair pin tucked in wave
    pts=[]
    for i in range(48):
        a=2*math.pi*i/48; rr = 18 if i%4 in (1,2) else 15
        pts.append(f"{218+rr*math.cos(a):.1f},{246+rr*math.sin(a):.1f}")
    s += f'<path d="M{" L".join(pts)} Z" fill="url(#plate)" stroke="#5a3a10"/><circle cx="218" cy="246" r="6" fill="url(#lens)" stroke="#5a3a10"/>'
    s += '<path d="M210,300 C208,250 234,210 288,200" stroke="#fff0c8" stroke-width="3" fill="none" opacity=".35" filter="url(#blur1)"/>'
    s += '</g></g>'
    return s

out = '/home/user/chars/out2/'
open(out+'ottilie-warm.html','w').write(page(ottilie("warm"), "Ottilie Vane", "Clockmaker · confident"))
open(out+'ottilie-determined.html','w').write(page(ottilie("determined"), "Ottilie Vane", "Clockmaker · determined"))
print("ok")

import math, random, sys
sys.path.insert(0, '/home/user/chars')
from chars import frame_and_bg

EXTRA_DEFS = '''
<radialGradient id="skin2" cx=".42" cy=".4" r=".7"><stop offset="0" stop-color="#fde3cc"/><stop offset=".6" stop-color="#f2c4a4"/><stop offset="1" stop-color="#d89a7c"/></radialGradient>
<linearGradient id="hair2" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#c8693a"/><stop offset=".45" stop-color="#94441f"/><stop offset="1" stop-color="#4e1d0b"/></linearGradient>
<linearGradient id="hairHi" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#f0a070" stop-opacity="0"/><stop offset=".5" stop-color="#f6b080" stop-opacity=".7"/><stop offset="1" stop-color="#f0a070" stop-opacity="0"/></linearGradient>
<radialGradient id="iris" cx=".45" cy=".4" r=".6"><stop offset="0" stop-color="#d8c05a"/><stop offset=".35" stop-color="#6a9a4a"/><stop offset=".8" stop-color="#2f5a34"/><stop offset="1" stop-color="#1a2e1c"/></radialGradient>
<linearGradient id="lip" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#c9605e"/><stop offset="1" stop-color="#a8464a"/></linearGradient>
<linearGradient id="vest" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#1f4a48"/><stop offset=".5" stop-color="#2d6460"/><stop offset="1" stop-color="#16302f"/></linearGradient>
<pattern id="pin" width="10" height="10" patternUnits="userSpaceOnUse"><rect width="10" height="10" fill="none"/><line x1="5" y1="0" x2="5" y2="10" stroke="#e8c470" stroke-opacity=".18" stroke-width="1"/></pattern>
<radialGradient id="bokeh" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="#fff0c0" stop-opacity=".55"/><stop offset=".7" stop-color="#ffd080" stop-opacity=".25"/><stop offset="1" stop-color="#ffd080" stop-opacity="0"/></radialGradient>
<linearGradient id="plate" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffe9a8"/><stop offset=".5" stop-color="#d9a648"/><stop offset="1" stop-color="#8a5a18"/></linearGradient>
<linearGradient id="cplate" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffc49a"/><stop offset=".5" stop-color="#c06a3a"/><stop offset="1" stop-color="#6a2e12"/></linearGradient>
<filter id="blur1"><feGaussianBlur stdDeviation="1.2"/></filter>
<filter id="blur5"><feGaussianBlur stdDeviation="5"/></filter>
'''

def bokeh(seed, cols=("#fff0c0",)):
    r = random.Random(seed); s = ""
    for _ in range(18):
        s += f'<circle cx="{r.uniform(40,560):.0f}" cy="{r.uniform(40,620):.0f}" r="{r.uniform(10,38):.0f}" fill="url(#bokeh)"/>'
    return s

def ottilie(expr="warm"):
    s = bokeh(5)
    # back hair mass with volume
    s += '<path d="M175,330 C158,230 214,150 300,146 C390,150 446,230 428,330 C436,410 420,480 410,520 L190,520 C178,480 166,410 175,330 Z" fill="url(#hair2)"/>'
    for k in range(9):
        x = 190 + k*28
        s += f'<path d="M{x},230 C{x-10+k*2},330 {x-4},430 {x+4},515" stroke="#3e1608" stroke-width="2" fill="none" opacity=".35"/>'
    # braided crown bun
    for k in range(9):
        a = math.pi + k*math.pi/8
        bx, by = 300 + 78*math.cos(a), 150 + 40*math.sin(a)
        s += f'<ellipse cx="{bx:.0f}" cy="{by:.0f}" rx="24" ry="15" fill="url(#hair2)" stroke="#4e1d0b" stroke-width="1.5" transform="rotate({math.degrees(a)+90:.0f} {bx:.0f} {by:.0f})"/>'
        s += f'<path d="M{bx-12:.0f},{by-4:.0f} q12,-7 24,0" stroke="#f6b080" stroke-width="2" fill="none" opacity=".55" transform="rotate({math.degrees(a)+90:.0f} {bx:.0f} {by:.0f})"/>'
    s += '<ellipse cx="300" cy="118" rx="58" ry="40" fill="url(#hair2)"/><path d="M256,110 C280,88 320,86 346,106" stroke="#f6b080" stroke-width="3" fill="none" opacity=".6"/><path d="M262,124 C285,108 318,106 340,122" stroke="#3e1608" stroke-width="2" fill="none" opacity=".5"/>'
    # hairpins: pencil + gear pin with gem
    s += '<line x1="236" y1="88" x2="376" y2="140" stroke="#e8c470" stroke-width="7" stroke-linecap="round"/><path d="M372,138 L392,146 L376,152 Z" fill="#2a1a0e"/><rect x="236" y="83" width="14" height="10" rx="2" fill="#d07a7a" transform="rotate(20 243 88)"/>'
    n=12; pts=[]
    for i in range(n*4):
        a=2*math.pi*i/(n*4); rr = 22 if i%4 in (1,2) else 18
        pts.append(f"{362+rr*math.cos(a):.1f},{92+rr*math.sin(a):.1f}")
    s += f'<path d="M{" L".join(pts)} Z" fill="url(#plate)" stroke="#5a3a10" stroke-width="1.5"/><circle cx="362" cy="92" r="8" fill="url(#lens)" stroke="#5a3a10"/><circle cx="359" cy="89" r="2.5" fill="#fff"/>'
    # shoulders, blouse sleeves
    s += '<path d="M50,760 C58,630 130,565 236,540 L364,540 C470,565 542,630 550,760 Z" fill="url(#blouse)"/>'
    s += '<path d="M70,760 C80,680 120,620 170,590 C150,650 140,710 140,760 Z" fill="#cdb894" opacity=".55"/><path d="M530,760 C520,680 480,620 430,590 C450,650 460,710 460,760 Z" fill="#b8a07a" opacity=".55"/>'
    # puff sleeve folds
    for k in range(5):
        s += f'<path d="M{90+k*14},{640+k*20} q20,-6 40,4" stroke="#b8a07a" stroke-width="2" fill="none" opacity=".6"/><path d="M{510-k*14},{640+k*20} q-20,-6 -40,4" stroke="#a8906a" stroke-width="2" fill="none" opacity=".6"/>'
    # waistcoat (teal, pinstripe) with brass buttons
    s += '<path d="M190,575 C230,560 260,560 270,600 L300,760 L330,600 C340,560 370,560 410,575 L440,760 L160,760 Z" fill="url(#vest)"/><path d="M190,575 C230,560 260,560 270,600 L300,760 L330,600 C340,560 370,560 410,575 L440,760 L160,760 Z" fill="url(#pin)"/>'
    s += '<path d="M270,600 L300,760 L330,600" stroke="#e8c470" stroke-width="2" fill="none" opacity=".7"/>'
    for y in (640, 690, 740):
        s += f'<circle cx="{300-(760-y)*0.2:.0f}" cy="{y}" r="6" fill="url(#brassBall)" stroke="#5a3a10"/>'
    # watch chain across vest
    s += '<path d="M200,680 C250,710 330,712 384,676" stroke="#e8c470" stroke-width="3" fill="none" stroke-dasharray="4 3"/><circle cx="388" cy="672" r="10" fill="url(#brassBall)" stroke="#5a3a10"/>'
    # leather straps (tool harness) over shoulders
    s += '<path d="M176,566 L206,760 L228,760 L198,560 Z" fill="url(#leather)"/><path d="M424,566 L394,760 L372,760 L402,560 Z" fill="url(#leather)"/>'
    for y in range(580, 760, 14):
        s += f'<line x1="{184+(y-566)*0.15:.0f}" y1="{y}" x2="{186+(y-566)*0.15:.0f}" y2="{y+6}" stroke="#d9b070" stroke-width="1.2" opacity=".7"/><line x1="{416-(y-566)*0.15:.0f}" y1="{y}" x2="{414-(y-566)*0.15:.0f}" y2="{y+6}" stroke="#d9b070" stroke-width="1.2" opacity=".7"/>'
    s += '<rect x="186" y="626" width="22" height="14" rx="3" fill="none" stroke="url(#brass)" stroke-width="3"/><rect x="392" y="626" width="22" height="14" rx="3" fill="none" stroke="url(#brass)" stroke-width="3"/>'
    # screwdriver in strap
    s += '<line x1="410" y1="600" x2="436" y2="700" stroke="#9aa3ac" stroke-width="4"/><rect x="402" y="586" width="10" height="26" rx="4" fill="#8a2a2a" transform="rotate(-15 407 599)"/>'
    # neck: slender with shading
    s += '<path d="M270,410 C272,450 268,490 258,525 L342,525 C332,490 328,450 330,410 Z" fill="#f0c0a0"/>'
    s += '<path d="M270,420 C285,452 315,452 330,420 L331,446 C315,470 285,470 270,446 Z" fill="#c9876a" opacity=".55"/>'
    s += '<path d="M330,430 C328,470 334,500 342,525 L326,525 C320,490 322,460 330,430 Z" fill="#c9876a" opacity=".4"/>'
    # lace high collar with scallops
    s += '<path d="M246,510 C262,494 338,494 354,510 L366,556 C340,544 260,544 234,556 Z" fill="#fbf3e2" stroke="#d6c4a0" stroke-width="1.5"/>'
    for k in range(12):
        x = 238 + k*11
        s += f'<path d="M{x},{556-(4 if 4<k<8 else 0)} a5.5,5.5 0 0,0 11,0" fill="#fbf3e2" stroke="#d6c4a0" stroke-width="1.2"/>'
        s += f'<circle cx="{x+5.5}" cy="{540-(3 if 4<k<8 else 0)}" r="1.6" fill="#d6c4a0"/>'
    for k in range(6):
        s += f'<path d="M{252+k*16},{504+ (k%2)*2} q4,10 0,22" stroke="#d6c4a0" stroke-width="1.2" fill="none"/>'
    # jabot ruffle
    s += '<path d="M282,556 C270,580 290,590 278,610 C296,604 304,604 322,610 C310,590 330,580 318,556 Z" fill="#fbf3e2" stroke="#d6c4a0" stroke-width="1.5"/>'
    s += '<path d="M290,566 q10,8 20,0 M288,584 q12,8 24,0" stroke="#d6c4a0" stroke-width="1.2" fill="none"/>'
    # cameo brooch
    s += '<ellipse cx="300" cy="552" rx="21" ry="25" fill="url(#brassBall)" stroke="#5a3a10" stroke-width="2"/>'
    for k in range(14):
        a = k*2*math.pi/14
        s += f'<circle cx="{300+21*math.cos(a):.1f}" cy="{552+25*math.sin(a):.1f}" r="2" fill="#fff0b8"/>'
    s += '<ellipse cx="300" cy="552" rx="13" ry="17" fill="#2a6a5a"/><path d="M296,560 C292,552 296,542 302,542 C306,544 306,548 303,550 C308,552 308,560 304,563 Z" fill="#e9f5ee" opacity=".9"/>'
    # ears with gear earrings
    s += '<ellipse cx="208" cy="320" rx="13" ry="22" fill="#eab496"/><path d="M210,306 C204,314 206,328 212,334" stroke="#c9876a" stroke-width="2" fill="none"/>'
    s += '<ellipse cx="392" cy="320" rx="13" ry="22" fill="#dca184"/>'
    for ex in (206, 394):
        s += f'<line x1="{ex}" y1="342" x2="{ex}" y2="358" stroke="#e8c470" stroke-width="2"/>'
        pts=[]
        for i in range(32):
            a=2*math.pi*i/32; rr = 10 if i%4 in (1,2) else 8
            pts.append(f"{ex+rr*math.cos(a):.1f},{368+rr*math.sin(a):.1f}")
        s += f'<path d="M{" L".join(pts)} Z" fill="url(#plate)" stroke="#5a3a10"/><circle cx="{ex}" cy="368" r="4" fill="#3fbf9f"/>'
    # face
    face = "M300,198 C360,198 394,244 394,300 C394,340 378,378 350,408 C332,428 316,440 300,440 C284,440 268,428 250,408 C222,378 206,340 206,300 C206,244 240,198 300,198 Z"
    s += f'<path d="{face}" fill="url(#skin2)"/>'
    # contour: cheekbones and jaw shadow (light from upper left)
    s += '<path d="M372,230 C392,260 396,300 390,330 C384,368 366,396 344,418 C320,436 306,440 300,440 C330,424 358,390 370,350 C378,315 380,270 372,230 Z" fill="#c9876a" opacity=".45"/>'
    s += '<path d="M222,352 C236,374 252,388 266,396 C246,392 230,380 222,352 Z" fill="#c9876a" opacity=".35" filter="url(#blur1)"/>'
    s += '<path d="M378,352 C364,374 348,388 334,396 C354,392 370,380 378,352 Z" fill="#b87050" opacity=".4" filter="url(#blur1)"/>'
    # cheekbone highlights + blush
    s += '<ellipse cx="246" cy="338" rx="22" ry="10" fill="#fff3e6" opacity=".45" filter="url(#blur5)"/><ellipse cx="250" cy="356" rx="24" ry="13" fill="#ef8d84" opacity=".3" filter="url(#blur5)"/><ellipse cx="352" cy="356" rx="22" ry="12" fill="#ef8d84" opacity=".26" filter="url(#blur5)"/>'
    # freckles
    r = random.Random(3)
    for _ in range(18):
        s += f'<circle cx="{r.choice([r.uniform(236,276), r.uniform(324,364)]):.0f}" cy="{r.uniform(330,352):.0f}" r="{r.uniform(.8,1.6):.1f}" fill="#b0603a" opacity=".45"/>'
    # front hair: soft side-swept waves
    s += '<path d="M206,300 C192,222 238,170 306,168 C372,168 414,214 396,302 C392,262 374,232 346,220 C316,246 262,258 222,256 C212,268 208,284 206,300 Z" fill="url(#hair2)"/>'
    s += '<path d="M230,200 C266,184 318,184 346,206 C312,232 268,244 224,244 C222,226 224,210 230,200 Z" fill="url(#hairHi)"/>'
    s += '<path d="M252,190 C288,182 326,190 348,210 C330,218 300,226 278,230 C286,214 276,200 252,190 Z" fill="#d6ccc4" opacity=".55"/>'
    for k in range(7):
        s += f'<path d="M{226+k*16},{250-k*4} C{250+k*14},{224-k*3} {290+k*10},{214-k} {340+k*4},{212+k*2}" stroke="#4e1d0b" stroke-width="1.6" fill="none" opacity=".45"/>'
        s += f'<path d="M{232+k*16},{244-k*4} C{254+k*14},{220-k*3} {292+k*10},{210-k} {336+k*4},{210+k*2}" stroke="#f6b080" stroke-width="1.2" fill="none" opacity=".45"/>'
    # wisps at temples and face-framing curls
    s += '<path d="M214,256 C200,290 206,330 218,360 C212,380 214,400 224,414 C206,396 196,360 200,320 C202,290 206,270 214,256 Z" fill="url(#hair2)"/>'
    s += '<path d="M388,256 C402,292 398,334 388,362 C394,384 390,404 380,418 C398,398 408,360 404,320 C402,290 398,270 388,256 Z" fill="#6a2a10"/>'
    s += '<path d="M220,270 C210,300 214,330 224,352" stroke="#f6b080" stroke-width="1.5" fill="none" opacity=".6"/>'
    # long locks over shoulders
    s += '<path d="M200,380 C186,440 196,500 232,540 C206,520 186,470 188,420 Z" fill="url(#hair2)"/><path d="M402,380 C416,440 406,500 370,540 C396,520 416,470 414,420 Z" fill="#6a2a10"/>'
    # goggles: leather strap with stitches, detailed lenses
    s += '<path d="M196,234 C236,210 364,210 404,234 L404,250 C364,226 236,226 196,250 Z" fill="url(#leather)"/>'
    s += '<path d="M200,238 C240,216 360,216 400,238" stroke="#e8c088" stroke-width="1.3" fill="none" stroke-dasharray="4 4" opacity=".8"/>'
    for gx in (256, 344):
        s += f'<circle cx="{gx}" cy="222" r="36" fill="url(#brassBall)" stroke="#5a3a10" stroke-width="2"/>'
        s += f'<circle cx="{gx}" cy="222" r="30" fill="url(#copper)" stroke="#5a3a10" stroke-width="1.5"/>'
        s += f'<circle cx="{gx}" cy="222" r="24" fill="url(#lens)"/>'
        s += f'<circle cx="{gx}" cy="222" r="16" fill="none" stroke="#bff5e4" stroke-width="1" opacity=".6"/>'
        s += f'<path d="M{gx-16},{214} A19,19 0 0,1 {gx+2},{202}" stroke="#fff" stroke-width="4" fill="none" opacity=".8" stroke-linecap="round"/><circle cx="{gx+12}" cy="232" r="3" fill="#fff" opacity=".6"/>'
        for k in range(12):
            a = k*math.pi/6
            s += f'<circle cx="{gx+33*math.cos(a):.1f}" cy="{222+33*math.sin(a):.1f}" r="1.7" fill="#5a3a10"/>'
    s += '<rect x="288" y="214" width="24" height="15" rx="5" fill="url(#brassBall)" stroke="#5a3a10"/><circle cx="380" cy="196" r="7" fill="url(#brassBall)" stroke="#5a3a10"/><line x1="380" y1="190" x2="380" y2="202" stroke="#5a3a10"/>'
    # eyebrows: elegant tapered arcs
    lift = -3 if expr == "warm" else 2
    s += f'<path d="M226,{284+lift} C238,{268+lift} 262,{266+lift} 282,{276+lift} C264,{272+lift} 242,{274+lift} 228,{288+lift} Z" fill="#6a2a10"/>'
    s += f'<path d="M374,{284+lift} C362,{268+lift} 338,{266+lift} 318,{276+lift} C336,{272+lift} 358,{274+lift} 372,{288+lift} Z" fill="#5a2210"/>'
    # eyes
    for ex, side in ((256, -1), (344, 1)):
        ey = 306
        lid = 0 if expr == "warm" else 3
        # eyeshadow
        s += f'<ellipse cx="{ex}" cy="{ey-10}" rx="30" ry="12" fill="#b8705a" opacity=".3" filter="url(#blur5)"/>'
        # crease
        s += f'<path d="M{ex-24},{ey-10} C{ex-10},{ey-24} {ex+12},{ey-24} {ex+26},{ey-12}" stroke="#b07052" stroke-width="1.6" fill="none" opacity=".75"/>'
        # sclera
        s += f'<path d="M{ex-27},{ey} C{ex-14},{ey-16+lid} {ex+14},{ey-17+lid} {ex+27},{ey-3} C{ex+14},{ey+12} {ex-12},{ey+13} {ex-27},{ey} Z" fill="#fbf6ee"/>'
        # iris
        s += f'<circle cx="{ex+1}" cy="{ey-1}" r="13" fill="url(#iris)"/>'
        for k in range(16):
            a = k*math.pi/8
            s += f'<line x1="{ex+1+6*math.cos(a):.1f}" y1="{ey-1+6*math.sin(a):.1f}" x2="{ex+1+12*math.cos(a):.1f}" y2="{ey-1+12*math.sin(a):.1f}" stroke="#d8c05a" stroke-width=".8" opacity=".5"/>'
        s += f'<circle cx="{ex+1}" cy="{ey-1}" r="13" fill="none" stroke="#14241a" stroke-width="1.8"/><circle cx="{ex+1}" cy="{ey-1}" r="5.5" fill="#0c0c0a"/>'
        s += f'<circle cx="{ex-4}" cy="{ey-6}" r="3.6" fill="#fff"/><circle cx="{ex+6}" cy="{ey+4}" r="1.6" fill="#fff" opacity=".8"/>'
        # upper lid shadow on eye
        s += f'<path d="M{ex-26},{ey-1} C{ex-14},{ey-15+lid} {ex+14},{ey-16+lid} {ex+26},{ey-3} C{ex+14},{ey-10+lid} {ex-14},{ey-9+lid} {ex-26},{ey-1} Z" fill="#7a4a3a" opacity=".35"/>'
        # upper lash line with flick
        flick = f"L{ex+side*34},{ey-12}" if side == 1 else f"L{ex-34},{ey-12}"
        if side == 1:
            s += f'<path d="M{ex-28},{ey+1} C{ex-14},{ey-17+lid} {ex+14},{ey-18+lid} {ex+28},{ey-4} L{ex+35},{ey-12} L{ex+27},{ey-1} C{ex+14},{ey-13+lid} {ex-14},{ey-12+lid} {ex-28},{ey+1} Z" fill="#2a1208"/>'
        else:
            s += f'<path d="M{ex+28},{ey+1} C{ex+14},{ey-17+lid} {ex-14},{ey-18+lid} {ex-28},{ey-4} L{ex-35},{ey-12} L{ex-27},{ey-1} C{ex-14},{ey-13+lid} {ex+14},{ey-12+lid} {ex+28},{ey+1} Z" fill="#2a1208"/>'
        # lashes
        for k in range(5):
            t = 0.2 + k*0.16
            lx = ex - 22 + t*44 if side == 1 else ex + 22 - t*44
            ly = ey - 14 + lid + (abs(t-0.5)*10)
            s += f'<path d="M{lx:.1f},{ly:.1f} q{side*3},-6 {side*6},-8" stroke="#2a1208" stroke-width="1.6" fill="none" stroke-linecap="round"/>'
        # lower lash line
        s += f'<path d="M{ex-22},{ey+6} C{ex-10},{ey+12} {ex+10},{ey+12} {ex+22},{ey+5}" stroke="#7a4a3a" stroke-width="1.4" fill="none" opacity=".8"/>'
    # nose: delicate
    s += '<path d="M304,312 C306,330 312,346 312,354" stroke="#c9876a" stroke-width="3" fill="none" opacity=".5" filter="url(#blur1)"/>'
    s += '<path d="M296,320 C295,332 296,340 297,346" stroke="#fff4ea" stroke-width="3" fill="none" opacity=".6" stroke-linecap="round"/>'
    s += '<path d="M288,356 C292,362 298,362 300,360 C302,362 308,362 312,356" stroke="#a8604a" stroke-width="2" fill="none" stroke-linecap="round"/><circle cx="300" cy="352" r="5" fill="#fff4ea" opacity=".35"/>'
    # lips
    if expr == "warm":
        upper = "M270,390 C280,382 292,380 300,385 C308,380 320,382 330,390 C318,393 306,394 300,394 C294,394 282,393 270,390 Z"
        lower = "M270,390 C282,394 318,394 330,390 C324,406 312,412 300,412 C288,412 276,406 270,390 Z"
        s += f'<path d="{lower}" fill="url(#lip)"/><path d="{upper}" fill="#b85656"/>'
        s += '<path d="M268,389 C284,396 316,396 332,389" stroke="#6a2a2a" stroke-width="2" fill="none" stroke-linecap="round"/>'
        s += '<path d="M276,392 C288,398 312,398 324,392 C312,396 288,396 276,392 Z" fill="#fff7f0" opacity=".9"/>'
        s += '<path d="M264,384 C266,388 268,390 270,391 M336,384 C334,388 332,390 330,391" stroke="#b07052" stroke-width="1.6" fill="none"/>'
    else:
        upper = "M272,390 C282,383 292,381 300,386 C308,381 318,383 328,390 C318,392 306,393 300,393 C294,393 282,392 272,390 Z"
        lower = "M272,390 C284,393 316,393 328,390 C322,402 312,407 300,407 C288,407 278,402 272,390 Z"
        s += f'<path d="{lower}" fill="url(#lip)"/><path d="{upper}" fill="#b85656"/>'
        s += '<path d="M272,390 C286,393 314,393 328,390" stroke="#6a2a2a" stroke-width="2" fill="none" stroke-linecap="round"/>'
    s += '<ellipse cx="304" cy="400" rx="9" ry="3" fill="#fff" opacity=".35"/>'
    # rim light on left edge of face/hair
    s += '<path d="M208,300 C208,250 236,206 290,198" stroke="#fff0c8" stroke-width="3" fill="none" opacity=".35" filter="url(#blur1)"/>'
    return s

def pim(expr="cheerful"):
    s = bokeh(11)
    s += '<ellipse cx="300" cy="610" rx="210" ry="36" fill="#1a3a3a" opacity=".25" filter="url(#soft8)"/>'
    # brass branch perch with leaves
    s += '<path d="M70,612 C200,596 400,600 530,616 L530,632 C400,618 200,614 70,630 Z" fill="url(#bronze2)"/>'
    s += '<path d="M70,612 C200,596 400,600 530,616" stroke="#ffe9a8" stroke-width="2" fill="none" opacity=".6"/>'
    for (lx, ly, ang, col) in [(110, 606, -30, "#5fbf9a"), (140, 600, -60, "#8fd6a8"), (470, 612, -150, "#5fbf9a"), (500, 606, -120, "#e0b24a")]:
        s += f'<g transform="translate({lx},{ly}) rotate({ang})"><path d="M0,0 C10,-12 30,-12 40,0 C30,12 10,12 0,0 Z" fill="{col}" fill-opacity=".85" stroke="#f3e3a6" stroke-width="1"/><line x1="0" y1="0" x2="38" y2="0" stroke="#f3e3a6" stroke-width=".8"/></g>'
    # wind-up key, ornate trefoil bow
    s += '<g transform="translate(198,392) rotate(-40)">'
    s += '<rect x="-8" y="-50" width="16" height="70" fill="url(#plate)" stroke="#5a3a10" stroke-width="1.5"/>'
    for (cx, cy) in [(0, -78), (-24, -62), (24, -62)]:
        s += f'<circle cx="{cx}" cy="{cy}" r="17" fill="none" stroke="url(#brass)" stroke-width="8"/><circle cx="{cx}" cy="{cy}" r="17" fill="none" stroke="#5a3a10" stroke-width="1"/>'
    s += '<circle cx="0" cy="-62" r="8" fill="url(#brassBall)" stroke="#5a3a10"/><rect x="-14" y="-52" width="28" height="8" rx="3" fill="url(#brassBall)" stroke="#5a3a10"/></g>'
    # tail feathers
    for k in range(5):
        a = -28 + k*11
        s += f'<g transform="rotate({a} 196 470)"><path d="M196,470 L74,452 C66,458 66,470 74,476 Z" fill="url(#cplate)" stroke="#5a2a10" stroke-width="1.6"/><line x1="190" y1="466" x2="84" y2="462" stroke="#ffd0a8" stroke-width="1.2" opacity=".6"/><circle cx="170" cy="466" r="2.5" fill="#ffe0b8"/></g>'
    # legs articulated
    for lx, d in ((268, -1), (332, 1)):
        s += f'<path d="M{lx},540 L{lx+d*4},572 L{lx-d*2},604" stroke="#4a3a2a" stroke-width="9" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
        s += f'<circle cx="{lx+d*4}" cy="572" r="6" fill="url(#brassBall)" stroke="#2a1a0a"/>'
        s += f'<path d="M{lx-d*2},604 l-18,8 M{lx-d*2},604 l2,13 M{lx-d*2},604 l18,7" stroke="#3a2a1a" stroke-width="6" stroke-linecap="round"/>'
    # body
    s += '<ellipse cx="300" cy="455" rx="138" ry="118" fill="url(#brassBall)" stroke="#5a3a10" stroke-width="3"/>'
    # feather plates (scallops) across chest/belly
    for row in range(5):
        y = 410 + row*30
        half = 110 - abs(row-1.5)*16
        cnt = int(half*2/30)
        for k in range(cnt):
            x = 300 - half + 15 + k*30 + (15 if row % 2 else 0)
            if x > 300 + half - 10: continue
            if (x-300)**2/130**2 + (y-455)**2/110**2 > 0.9: continue
            s += f'<path d="M{x-15},{y} A15,15 0 0,0 {x+15},{y}" fill="url(#plate)" stroke="#7a5418" stroke-width="1.4"/>'
            s += f'<path d="M{x-10},{y+4} A11,11 0 0,0 {x+10},{y+4}" stroke="#fff0b8" stroke-width="1" fill="none" opacity=".55"/>'
    # chest porthole w/ gear train
    s += '<circle cx="300" cy="468" r="50" fill="#1e140a" stroke="url(#brass)" stroke-width="9"/>'
    for k in range(16):
        a = k*2*math.pi/16
        s += f'<circle cx="{300+50*math.cos(a):.1f}" cy="{468+50*math.sin(a):.1f}" r="2.6" fill="#fff0b8" stroke="#7a5418" stroke-width=".8"/>'
    def gearp(cx, cy, r, n, rot=0):
        pts=[]
        for i in range(n*4):
            a=2*math.pi*i/(n*4)+rot; rr = r if i%4 in (1,2) else r*0.82
            pts.append(f"{cx+rr*math.cos(a):.1f},{cy+rr*math.sin(a):.1f}")
        return f'<path d="M{" L".join(pts)} Z" fill="url(#plate)" stroke="#5a3a10" stroke-width="1.2"/><circle cx="{cx}" cy="{cy}" r="{r*0.25:.1f}" fill="#5a3a10"/>'
    s += gearp(288, 476, 26, 12) + gearp(320, 448, 15, 8, .2) + gearp(318, 494, 11, 7)
    s += '<circle cx="300" cy="468" r="44" fill="url(#glow)" opacity=".55"/><path d="M268,446 A40,40 0 0,1 300,428" stroke="#fff" stroke-width="5" fill="none" opacity=".55" stroke-linecap="round"/>'
    # wings: layered feather plates
    for side in (-1, 1):
        bx = 300 + side*118
        for k in range(5):
            y0 = 400 + k*24
            s += f'<path d="M{bx},{y0} C{bx+side*50},{y0+10} {bx+side*64},{y0+40} {bx+side*40},{y0+70} C{bx+side*24},{y0+54} {bx+side*8},{y0+30} {bx},{y0} Z" fill="url(#cplate)" stroke="#5a2a10" stroke-width="1.6"/>'
            s += f'<path d="M{bx+side*6},{y0+6} C{bx+side*38},{y0+16} {bx+side*50},{y0+36} {bx+side*38},{y0+58}" stroke="#ffd0a8" stroke-width="1.2" fill="none" opacity=".55"/>'
        s += f'<circle cx="{bx}" cy="404" r="9" fill="url(#brassBall)" stroke="#5a3a10"/>'
    # neck collar ring
    s += '<path d="M206,360 C250,388 350,388 394,360 L398,376 C350,406 250,406 202,376 Z" fill="url(#copper)" stroke="#5a2a10" stroke-width="2"/>'
    for k in range(9):
        x = 214 + k*22; y = 372 + math.sin(k/8*math.pi)*14
        s += f'<circle cx="{x}" cy="{y:.0f}" r="3" fill="#ffe0b8"/>'
    # head
    s += '<circle cx="300" cy="262" r="114" fill="url(#brassBall)" stroke="#5a3a10" stroke-width="3"/>'
    # engraved filigree on head
    s += '<path d="M226,200 C246,176 270,186 266,204 C262,218 244,214 248,202 M374,200 C354,176 330,186 334,204 C338,218 356,214 352,202" stroke="#8a5a18" stroke-width="2" fill="none" opacity=".7"/>'
    s += '<path d="M260,170 C280,160 320,160 340,170" stroke="#8a5a18" stroke-width="2" fill="none" opacity=".6"/>'
    s += '<path d="M222,196 C252,164 300,152 344,160" stroke="#fff6d0" stroke-width="10" fill="none" opacity=".35" stroke-linecap="round"/>'
    # side ear-gears
    s += gearp(188, 268, 20, 10) + gearp(412, 268, 20, 10)
    # crest plates
    for k, (x, a) in enumerate([(284, -18), (300, 0), (316, 18)]):
        s += f'<g transform="rotate({a} {x} 156)"><path d="M{x-8},158 C{x-10},120 {x+2},96 {x+12},100 C{x+4},120 {x+6},140 {x+8},158 Z" fill="url(#cplate)" stroke="#5a2a10" stroke-width="1.6"/></g>'
    # cheek blush plates
    s += '<circle cx="218" cy="312" r="18" fill="#f08a6a" opacity=".35" filter="url(#blur1)"/><circle cx="382" cy="312" r="18" fill="#f08a6a" opacity=".35" filter="url(#blur1)"/>'
    # eyes: lens with aperture blades
    for ex in (252, 348):
        ey = 258
        s += f'<circle cx="{ex}" cy="{ey}" r="44" fill="url(#brassBall)" stroke="#5a3a10" stroke-width="3"/>'
        s += f'<circle cx="{ex}" cy="{ey}" r="36" fill="url(#copper)" stroke="#5a3a10" stroke-width="1.5"/>'
        for k in range(12):
            a = k*math.pi/6
            s += f'<circle cx="{ex+40*math.cos(a):.1f}" cy="{ey+40*math.sin(a):.1f}" r="2.3" fill="#fff0b8" stroke="#7a5418" stroke-width=".7"/>'
        s += f'<circle cx="{ex}" cy="{ey}" r="30" fill="#0c2020"/>'
        pr = 20 if expr == "cheerful" else 16
        s += f'<circle cx="{ex+2}" cy="{ey+3}" r="{pr+6}" fill="url(#lens)"/>'
        for k in range(8):
            a = k*math.pi/4
            x1, y1 = ex+2+pr*0.45*math.cos(a), ey+3+pr*0.45*math.sin(a)
            x2, y2 = ex+2+(pr+5)*math.cos(a+0.5), ey+3+(pr+5)*math.sin(a+0.5)
            s += f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="#0e3a32" stroke-width="1.4" opacity=".7"/>'
        s += f'<circle cx="{ex+2}" cy="{ey+3}" r="{pr*0.42:.1f}" fill="#061212"/>'
        s += f'<circle cx="{ex-8}" cy="{ey-8}" r="7" fill="#fff"/><circle cx="{ex+12}" cy="{ey+12}" r="3" fill="#fff" opacity=".8"/>'
        s += f'<path d="M{ex-26},{ey-12} A30,30 0 0,1 {ex-4},{ey-29}" stroke="#fff" stroke-width="3" fill="none" opacity=".5" stroke-linecap="round"/>'
        if expr == "worried":
            tilt = 1 if ex < 300 else -1
            s += f'<path d="M{ex-32},{ey-44+tilt*10} L{ex+32},{ey-44-tilt*10}" stroke="url(#copper)" stroke-width="10" stroke-linecap="round"/>'
            s += f'<path d="M{ex-32},{ey-44+tilt*10} L{ex+32},{ey-44-tilt*10}" stroke="#5a2a10" stroke-width="1.5" stroke-linecap="round" fill="none" opacity=".6"/>'
        else:
            s += f'<path d="M{ex-26},{ey-50} C{ex-10},{ey-60} {ex+10},{ey-60} {ex+26},{ey-50}" stroke="url(#copper)" stroke-width="9" stroke-linecap="round" fill="none"/>'
    # beak with hinge
    if expr == "cheerful":
        s += '<path d="M280,306 L320,306 L300,330 Z" fill="url(#cplate)" stroke="#5a2a10" stroke-width="2" stroke-linejoin="round"/>'
        s += '<path d="M284,334 L316,334 L300,350 Z" fill="url(#cplate)" stroke="#5a2a10" stroke-width="2" stroke-linejoin="round"/>'
        s += '<path d="M286,328 L314,328 L312,336 L288,336 Z" fill="#5a1a0a"/>'
    else:
        s += '<path d="M282,308 L318,308 L300,338 Z" fill="url(#cplate)" stroke="#5a2a10" stroke-width="2" stroke-linejoin="round"/><line x1="290" y1="322" x2="310" y2="322" stroke="#5a2a10" stroke-width="1.5"/>'
        s += '<path d="M420,196 l12,-20 M432,212 l20,-10 M412,184 l2,-22" stroke="#9fc3e6" stroke-width="5" stroke-linecap="round"/>'
        s += '<path d="M404,300 c-4,10 -4,18 2,22 c6,-4 6,-12 -2,-22 z" fill="#bfe3ff" stroke="#6a9ac0" stroke-width="1"/>'
    s += '<circle cx="282" cy="307" r="3" fill="#ffe0b8"/><circle cx="318" cy="307" r="3" fill="#ffe0b8"/>'
    return s

def page(inner, name, sub, bg=("#f3d7a0", "#c98a4a")):
    h = frame_and_bg(inner, name, sub, bg)
    return h.replace("<defs>", "<defs>" + EXTRA_DEFS + '<linearGradient id="bronze2" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#e2b866"/><stop offset=".5" stop-color="#9a6a2c"/><stop offset="1" stop-color="#5d3c16"/></linearGradient>', 1)

out = '/home/user/chars/out2/'
import os; os.makedirs(out, exist_ok=True)
open(out+'ottilie-warm.html','w').write(page(ottilie("warm"), "Ottilie Vane", "Clockmaker · warm"))
open(out+'ottilie-determined.html','w').write(page(ottilie("determined"), "Ottilie Vane", "Clockmaker · determined"))
open(out+'pim-cheerful.html','w').write(page(pim("cheerful"), "Pim", "Clockwork sparrow · cheerful", ("#cfeee2", "#4f8a7a")))
open(out+'pim-worried.html','w').write(page(pim("worried"), "Pim", "Clockwork sparrow · worried", ("#d6e4f0", "#506a8a")))
print("ok")

import math
W, H = 600, 760
FONTS = "https://fonts.googleapis.com/css2?family=Cinzel:wght@700&family=Spectral:wght@500&display=swap"

def frame_and_bg(inner, name, sub, bg=("#f3d7a0", "#c98a4a")):
    gears = ""
    for (cx, cy, r, op) in [(90, 120, 70, .12), (520, 170, 50, .1), (480, 620, 90, .09), (110, 600, 40, .1)]:
        n = 14; pts = []
        for i in range(n*4):
            a = 2*math.pi*i/(n*4); rr = r if i % 4 in (1, 2) else r*0.85
            pts.append(f"{cx+rr*math.cos(a):.1f},{cy+rr*math.sin(a):.1f}")
        gears += f'<path d="M{" L".join(pts)} Z M{cx+r*0.3},{cy} A{r*0.3},{r*0.3} 0 1,0 {cx-r*0.3},{cy} A{r*0.3},{r*0.3} 0 1,0 {cx+r*0.3},{cy}" fill="#5a3410" fill-opacity="{op}" fill-rule="evenodd"/>'
    return f'''<!DOCTYPE html><html><head><meta charset="utf-8"><link rel="stylesheet" href="{FONTS}">
<style>html,body{{margin:0;background:#1a0f06}}</style></head><body>
<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">
<defs>
 <radialGradient id="bg" cx=".4" cy=".35" r=".8"><stop offset="0" stop-color="{bg[0]}"/><stop offset="1" stop-color="{bg[1]}"/></radialGradient>
 <linearGradient id="brass" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#fbe39a"/><stop offset=".35" stop-color="#d4a443"/><stop offset=".7" stop-color="#9a6a1c"/><stop offset="1" stop-color="#e8c470"/></linearGradient>
 <linearGradient id="copper" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#f6b88e"/><stop offset=".5" stop-color="#b8633a"/><stop offset="1" stop-color="#6e3216"/></linearGradient>
 <radialGradient id="brassBall" cx=".35" cy=".3" r=".8"><stop offset="0" stop-color="#fff2c0"/><stop offset=".3" stop-color="#e8bf5c"/><stop offset=".75" stop-color="#a8741f"/><stop offset="1" stop-color="#5a3a10"/></radialGradient>
 <radialGradient id="skin" cx=".38" cy=".38" r=".75"><stop offset="0" stop-color="#f7d6b8"/><stop offset=".65" stop-color="#eab896"/><stop offset="1" stop-color="#c98a6a"/></radialGradient>
 <linearGradient id="hair" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#a8582e"/><stop offset=".6" stop-color="#7a3a1c"/><stop offset="1" stop-color="#4a200e"/></linearGradient>
 <radialGradient id="lens" cx=".35" cy=".3" r=".8"><stop offset="0" stop-color="#e8fff8"/><stop offset=".35" stop-color="#7fe0c4"/><stop offset="1" stop-color="#1d6a56"/></radialGradient>
 <radialGradient id="glow" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="#ffd98a" stop-opacity=".8"/><stop offset="1" stop-color="#ffb84a" stop-opacity="0"/></radialGradient>
 <linearGradient id="leather" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#7a4a26"/><stop offset="1" stop-color="#4a2a14"/></linearGradient>
 <linearGradient id="blouse" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#f4ead6"/><stop offset=".7" stop-color="#e2d2b4"/><stop offset="1" stop-color="#c8b08a"/></linearGradient>
 <filter id="soft"><feGaussianBlur stdDeviation="3"/></filter>
 <filter id="soft8"><feGaussianBlur stdDeviation="8"/></filter>
 <filter id="shadow" x="-20%" y="-20%" width="140%" height="140%"><feDropShadow dx="0" dy="6" stdDeviation="8" flood-color="#000" flood-opacity=".45"/></filter>
 <clipPath id="oval"><ellipse cx="300" cy="350" rx="250" ry="310"/></clipPath>
</defs>
<rect width="{W}" height="{H}" fill="#1a0f06"/>
<g clip-path="url(#oval)"><rect width="{W}" height="{H}" fill="url(#bg)"/>{gears}
<ellipse cx="240" cy="260" rx="200" ry="180" fill="#fff4d6" opacity=".25" filter="url(#soft8)"/>
{inner}</g>
<ellipse cx="300" cy="350" rx="250" ry="310" fill="none" stroke="url(#brass)" stroke-width="16" filter="url(#shadow)"/>
<ellipse cx="300" cy="350" rx="236" ry="296" fill="none" stroke="#5a3a10" stroke-width="2" opacity=".6"/>
<ellipse cx="300" cy="350" rx="262" ry="322" fill="none" stroke="#e8c470" stroke-width="2" opacity=".5"/>
<g filter="url(#shadow)"><path d="M150,640 L450,640 L470,690 L450,740 L150,740 L130,690 Z" fill="#2a1a0c" stroke="url(#brass)" stroke-width="4"/></g>
<text x="300" y="694" text-anchor="middle" font-family="Cinzel, serif" font-weight="700" font-size="34" fill="#fbe6a8">{name}</text>
<text x="300" y="724" text-anchor="middle" font-family="Spectral, serif" font-weight="500" font-size="18" fill="#d9c48f">{sub}</text>
</svg></body></html>'''

def ottilie(expr="determined"):
    s = ""
    # back hair
    s += '<path d="M168,330 C150,220 210,140 300,138 C392,140 452,220 434,330 C440,400 420,470 400,500 L200,500 C180,470 160,400 168,330 Z" fill="url(#hair)"/>'
    # bun
    s += '<ellipse cx="318" cy="128" rx="70" ry="52" fill="url(#hair)"/><path d="M262,120 C290,95 345,92 378,118" stroke="#c46a38" stroke-width="5" fill="none" opacity=".6"/><path d="M270,140 C300,118 350,118 372,138" stroke="#4a200e" stroke-width="3" fill="none" opacity=".6"/>'
    # gear hairpin + pencil
    s += '<line x1="250" y1="95" x2="390" y2="150" stroke="#e8c470" stroke-width="7" stroke-linecap="round"/><path d="M384,148 L400,154 L388,160 Z" fill="#3a2a1a"/>'
    s += '<circle cx="372" cy="104" r="20" fill="url(#brass)" stroke="#5a3a10" stroke-width="2"/><circle cx="372" cy="104" r="7" fill="#7a3a1c"/>'
    for k in range(10):
        a = k*math.pi/5
        s += f'<rect x="{372+19*math.cos(a)-4:.1f}" y="{104+19*math.sin(a)-4:.1f}" width="8" height="8" fill="url(#brass)" transform="rotate({k*36} {372+19*math.cos(a):.1f} {104+19*math.sin(a):.1f})"/>'
    # body: blouse + apron
    s += '<path d="M60,760 C70,610 150,545 240,520 L360,520 C450,545 530,610 540,760 Z" fill="url(#blouse)"/>'
    s += '<path d="M60,760 C80,640 140,580 200,555 L230,760 Z" fill="#d8c6a2" opacity=".6"/>'
    # leather apron straps + bib
    s += '<path d="M200,548 L235,760 L365,760 L400,548 L372,540 L345,660 L255,660 L228,540 Z" fill="url(#leather)"/>'
    s += '<path d="M245,660 L355,660 L365,760 L235,760 Z" fill="url(#leather)"/><rect x="262" y="672" width="76" height="40" rx="6" fill="#5a3418" stroke="#c9a04a" stroke-width="2" stroke-dasharray="5 4"/>'
    s += '<circle cx="228" cy="560" r="8" fill="url(#brass)"/><circle cx="372" cy="560" r="8" fill="url(#brass)"/>'
    # tools in apron pocket
    s += '<line x1="280" y1="676" x2="276" y2="640" stroke="#9aa3ac" stroke-width="5" stroke-linecap="round"/><line x1="300" y1="676" x2="304" y2="636" stroke="#e8c470" stroke-width="6" stroke-linecap="round"/><line x1="320" y1="676" x2="326" y2="646" stroke="#6a3a1c" stroke-width="5" stroke-linecap="round"/>'
    # neck
    s += '<path d="M262,420 L262,500 C280,515 320,515 338,500 L338,420 Z" fill="#e2ab88"/><path d="M262,430 C285,460 315,460 338,430 L338,450 C315,480 285,480 262,450 Z" fill="#c98a6a" opacity=".6"/>'
    # high collar
    s += '<path d="M240,505 C260,485 340,485 360,505 L372,545 C340,530 260,530 228,545 Z" fill="#f4ead6" stroke="#c8b08a" stroke-width="2"/>'
    s += '<path d="M300,495 L300,540" stroke="#c8b08a" stroke-width="2"/>'
    # cameo/gear brooch
    s += '<ellipse cx="300" cy="530" rx="17" ry="21" fill="url(#brass)" stroke="#5a3a10" stroke-width="2"/><ellipse cx="300" cy="530" rx="10" ry="13" fill="#2a6a5a"/><circle cx="296" cy="525" r="3" fill="#bff5e4"/>'
    # loupe on chain
    s += '<path d="M320,540 C340,575 360,590 372,598" stroke="#e8c470" stroke-width="2.5" fill="none" stroke-dasharray="3 2"/><circle cx="380" cy="608" r="16" fill="url(#lens)" stroke="url(#brass)" stroke-width="5"/>'
    # ears
    s += '<ellipse cx="200" cy="318" rx="16" ry="26" fill="#e2ab88"/><ellipse cx="400" cy="318" rx="16" ry="26" fill="#d9a07e"/>'
    s += '<circle cx="200" cy="344" r="5" fill="url(#brass)"/><circle cx="400" cy="344" r="5" fill="url(#brass)"/>'
    # face
    face = "M300,188 C365,188 404,238 404,300 C404,352 380,396 346,421 C330,433 315,440 300,440 C285,440 270,433 254,421 C220,396 196,352 196,300 C196,238 235,188 300,188 Z"
    s += f'<path d="{face}" fill="url(#skin)"/>'
    # shading right side (light from upper left)
    s += '<path d="M360,205 C395,230 406,270 404,305 C402,352 380,396 346,421 C330,433 315,440 300,440 C335,425 372,380 380,320 C386,270 378,232 360,205 Z" fill="#c98a6a" opacity=".45"/>'
    # cheek blush
    s += '<ellipse cx="248" cy="360" rx="24" ry="14" fill="#e88a7a" opacity=".28" filter="url(#soft)"/><ellipse cx="354" cy="360" rx="22" ry="13" fill="#e88a7a" opacity=".22" filter="url(#soft)"/>'
    # front hair: side-swept fringe with grey streak
    s += '<path d="M196,300 C185,220 235,165 305,165 C370,165 420,215 406,300 C398,250 372,220 336,212 C300,240 250,252 214,250 C204,262 198,280 196,300 Z" fill="url(#hair)"/>'
    s += '<path d="M240,195 C272,188 318,190 345,210 C310,228 270,238 226,240 C228,222 232,206 240,195 Z" fill="#cfc4ba" opacity=".85"/>'
    s += '<path d="M232,236 C268,232 308,222 336,212" stroke="#4a200e" stroke-width="2" fill="none" opacity=".5"/>'
    # strands over shoulders
    s += '<path d="M200,300 C190,360 196,420 214,470 C200,430 184,380 196,330 Z" fill="#7a3a1c"/><path d="M404,300 C414,360 408,420 390,470 C404,430 418,380 406,330 Z" fill="#5a2a12"/>'
    # goggles on forehead
    s += '<path d="M190,228 C230,206 370,206 410,228" stroke="#3a2414" stroke-width="12" fill="none"/>'
    for gx in (258, 342):
        s += f'<circle cx="{gx}" cy="214" r="34" fill="url(#brass)" stroke="#5a3a10" stroke-width="2.5"/><circle cx="{gx}" cy="214" r="24" fill="url(#lens)"/><path d="M{gx-14},{204} A18,18 0 0,1 {gx+4},{194}" stroke="#fff" stroke-width="4" fill="none" opacity=".75" stroke-linecap="round"/>'
        for k in range(8):
            a = k*math.pi/4
            s += f'<circle cx="{gx+29*math.cos(a):.1f}" cy="{214+29*math.sin(a):.1f}" r="2" fill="#5a3a10"/>'
    s += '<rect x="290" y="206" width="20" height="14" rx="4" fill="url(#brass)" stroke="#5a3a10"/>'
    # eyebrows
    if expr == "determined":
        bl = "M226,282 C240,272 262,270 280,280"; br = "M320,280 C338,270 360,272 374,282"
    else:
        bl = "M226,280 C240,268 262,266 280,272"; br = "M320,272 C338,266 360,268 374,280"
    s += f'<path d="{bl}" stroke="#5a2a12" stroke-width="7" fill="none" stroke-linecap="round"/><path d="{br}" stroke="#5a2a12" stroke-width="7" fill="none" stroke-linecap="round"/>'
    # eyes
    for ex, flip in ((256, 1), (344, -1)):
        lid = 4 if expr == "determined" else 0
        s += f'<path d="M{ex-24},306 C{ex-12},{292+lid} {ex+12},{292+lid} {ex+24},306 C{ex+12},316 {ex-12},316 {ex-24},306 Z" fill="#fbf4ea"/>'
        s += f'<circle cx="{ex+2}" cy="305" r="10.5" fill="#4f7a4a"/><circle cx="{ex+2}" cy="305" r="5.5" fill="#1a1a14"/><circle cx="{ex-2}" cy="301" r="3" fill="#fff"/>'
        s += f'<path d="M{ex-26},307 C{ex-14},{290+lid} {ex+12},{289+lid} {ex+26},304" stroke="#3a1a0c" stroke-width="4" fill="none" stroke-linecap="round"/>'
        s += f'<path d="M{ex-18},318 C{ex-6},322 {ex+8},322 {ex+18},317" stroke="#b07a5a" stroke-width="1.5" fill="none" opacity=".7"/>'
        # crow's feet
        cx = ex + 30*(-1 if flip == 1 else 1)
        s += f'<path d="M{cx},300 l{6*(-1 if flip==1 else 1)},-3 M{cx},306 l{7*(-1 if flip==1 else 1)},1" stroke="#b07a5a" stroke-width="1.3" opacity=".6"/>'
    # nose
    s += '<path d="M298,318 C296,334 290,346 288,354 C294,360 306,360 312,354" stroke="#b07052" stroke-width="2.5" fill="none" stroke-linecap="round"/><path d="M304,320 C310,336 316,346 312,354" stroke="#d99a7a" stroke-width="3" fill="none" opacity=".5"/>'
    # mouth
    if expr == "determined":
        s += '<path d="M272,388 C288,384 312,384 328,388 C316,398 284,398 272,388 Z" fill="#b8605a"/><path d="M270,388 C290,382 310,382 330,388" stroke="#7a3430" stroke-width="2.5" fill="none" stroke-linecap="round"/>'
    else:
        s += '<path d="M266,384 C284,396 316,396 334,384 C322,404 278,404 266,384 Z" fill="#b8605a"/><path d="M262,382 C284,398 316,398 338,382" stroke="#7a3430" stroke-width="2.5" fill="none" stroke-linecap="round"/><path d="M276,388 C290,392 310,392 324,388 L322,391 C310,395 290,395 278,391 Z" fill="#fff6ee"/>'
        s += '<path d="M254,376 C258,384 262,388 266,390 M346,376 C342,384 338,388 334,390" stroke="#b07a5a" stroke-width="1.5" fill="none" opacity=".7"/>'
    # smudge of oil on cheek (character detail)
    s += '<path d="M352,330 c8,-2 16,0 18,6" stroke="#5a3a20" stroke-width="4" opacity=".35" stroke-linecap="round" filter="url(#soft)"/>'
    return s

def pim(expr="cheerful"):
    s = '<ellipse cx="300" cy="600" rx="200" ry="40" fill="#5a3410" opacity=".25" filter="url(#soft8)"/>'
    # wind-up key behind
    s += '<g transform="translate(196,392) rotate(-40)"><rect x="-10" y="-60" width="20" height="80" fill="url(#brass)" stroke="#5a3a10" stroke-width="2"/><path d="M0,-60 C-50,-110 -60,-60 -20,-62 Z M0,-60 C50,-110 60,-60 20,-62 Z" fill="url(#brass)" stroke="#5a3a10" stroke-width="2"/></g>'
    # tail fan
    for k, a in enumerate([-40, -22, -5]):
        s += f'<path d="M190,450 L80,{400+k*30} L92,{430+k*30} Z" fill="url(#copper)" stroke="#5a2a10" stroke-width="2" transform="rotate({a*0.3} 190 450)"/>'
    # legs
    s += '<path d="M265,540 L258,600 M258,600 l-20,8 M258,600 l6,12 M258,600 l18,6" stroke="#3a2a1a" stroke-width="8" stroke-linecap="round" fill="none"/>'
    s += '<path d="M335,540 L342,600 M342,600 l-18,6 M342,600 l-4,12 M342,600 l20,8" stroke="#3a2a1a" stroke-width="8" stroke-linecap="round" fill="none"/>'
    # perch
    s += '<rect x="120" y="598" width="360" height="22" rx="11" fill="url(#brass)" stroke="#5a3a10" stroke-width="2"/>'
    # body
    s += '<ellipse cx="300" cy="450" rx="135" ry="115" fill="url(#brassBall)" stroke="#5a3a10" stroke-width="3"/>'
    # rivet seams
    s += '<path d="M180,430 C240,470 360,470 420,430" stroke="#7a5418" stroke-width="2.5" fill="none" opacity=".7"/>'
    for k in range(9):
        t = k/8; x = 190 + t*220; y = 432 + math.sin(t*math.pi)*38
        s += f'<circle cx="{x:.0f}" cy="{y:.0f}" r="3.5" fill="#fff0b8" stroke="#7a5418"/>'
    # chest porthole with gear
    s += '<circle cx="300" cy="490" r="46" fill="#2a1a0c" stroke="url(#brass)" stroke-width="8"/>'
    n = 12; pts = []
    for i in range(n*4):
        a = 2*math.pi*i/(n*4) + .1; rr = 34 if i % 4 in (1, 2) else 28
        pts.append(f"{300+rr*math.cos(a):.1f},{490+rr*math.sin(a):.1f}")
    s += f'<path d="M{" L".join(pts)} Z" fill="url(#brass)" stroke="#5a3a10"/><circle cx="300" cy="490" r="8" fill="#5a3a10"/>'
    s += '<circle cx="300" cy="490" r="40" fill="url(#glow)" opacity=".6"/><path d="M272,470 A36,36 0 0,1 300,456" stroke="#fff" stroke-width="5" fill="none" opacity=".6" stroke-linecap="round"/>'
    # wings
    s += '<path d="M410,400 C470,420 490,480 450,540 C430,520 410,480 400,440 Z" fill="url(#copper)" stroke="#5a2a10" stroke-width="2.5"/>'
    s += '<path d="M190,400 C130,420 110,480 150,540 C170,520 190,480 200,440 Z" fill="url(#copper)" stroke="#5a2a10" stroke-width="2.5"/>'
    for (x1, y1) in [(420, 430), (430, 465), (435, 500)]:
        s += f'<path d="M{x1},{y1} l30,8" stroke="#5a2a10" stroke-width="2" opacity=".6"/>'
        s += f'<path d="M{600-x1},{y1} l-30,8" stroke="#5a2a10" stroke-width="2" opacity=".6"/>'
    # head
    s += '<circle cx="300" cy="270" r="112" fill="url(#brassBall)" stroke="#5a3a10" stroke-width="3"/>'
    s += '<path d="M220,200 C250,170 300,160 340,168" stroke="#fff6d0" stroke-width="10" fill="none" opacity=".35" stroke-linecap="round"/>'
    # head crest
    s += '<path d="M290,160 C280,120 300,100 320,110 C305,120 305,140 312,160 Z" fill="url(#copper)" stroke="#5a2a10" stroke-width="2"/><path d="M306,160 C310,125 335,115 350,128 C330,132 325,145 326,162 Z" fill="url(#copper)" stroke="#5a2a10" stroke-width="2"/>'
    # cheek plates
    s += '<circle cx="215" cy="310" r="20" fill="#e88a5a" opacity=".35"/><circle cx="385" cy="310" r="20" fill="#e88a5a" opacity=".35"/>'
    # eyes: big lens eyes
    for ex in (250, 350):
        s += f'<circle cx="{ex}" cy="262" r="40" fill="url(#brass)" stroke="#5a3a10" stroke-width="3"/>'
        for k in range(10):
            a = k*math.pi/5
            s += f'<circle cx="{ex+34*math.cos(a):.1f}" cy="{262+34*math.sin(a):.1f}" r="2.4" fill="#7a5418"/>'
        s += f'<circle cx="{ex}" cy="262" r="28" fill="#0f2a2a"/>'
        if expr == "cheerful":
            s += f'<circle cx="{ex+3}" cy="264" r="19" fill="url(#lens)"/><circle cx="{ex+3}" cy="264" r="8" fill="#0a1a1a"/><circle cx="{ex-6}" cy="253" r="7" fill="#fff"/><circle cx="{ex+10}" cy="272" r="3" fill="#fff" opacity=".8"/>'
            s += f'<path d="M{ex-28},258 C{ex-18},236 {ex+18},236 {ex+28},258" fill="none" stroke="#5a3a10" stroke-width="0"/>'
        else:
            s += f'<circle cx="{ex+2}" cy="268" r="17" fill="url(#lens)"/><circle cx="{ex+2}" cy="270" r="7" fill="#0a1a1a"/><circle cx="{ex-5}" cy="260" r="6" fill="#fff"/>'
            # worried brow plates
            tilt = 12 if ex < 300 else -12
            s += f'<path d="M{ex-30},{226+(tilt if ex<300 else 0)} L{ex+30},{226+(0 if ex<300 else -tilt)}" stroke="url(#copper)" stroke-width="9" stroke-linecap="round"/>'
    # beak
    if expr == "cheerful":
        s += '<path d="M282,312 L318,312 L300,342 Z" fill="url(#copper)" stroke="#5a2a10" stroke-width="2.5" stroke-linejoin="round"/><path d="M286,318 L314,318 L300,334 Z" fill="#7a3a1c" opacity=".5"/>'
        s += '<path d="M284,312 C292,306 308,306 316,312" stroke="#5a2a10" stroke-width="2" fill="none"/>'
    else:
        s += '<path d="M286,314 L314,314 L300,336 Z" fill="url(#copper)" stroke="#5a2a10" stroke-width="2.5" stroke-linejoin="round"/>'
        s += '<path d="M400,210 l10,-18 M412,222 l18,-10" stroke="#9fc3e6" stroke-width="5" stroke-linecap="round"/>'
    return s

open('/home/user/chars/out/ottilie-determined.html', 'w').write(frame_and_bg(ottilie("determined"), "Ottilie Vane", "Clockmaker · determined"))
open('/home/user/chars/out/ottilie-warm.html', 'w').write(frame_and_bg(ottilie("warm"), "Ottilie Vane", "Clockmaker · warm"))
open('/home/user/chars/out/pim-cheerful.html', 'w').write(frame_and_bg(pim("cheerful"), "Pim", "Clockwork sparrow · cheerful", bg=("#cfeee2", "#4f8a7a")))
open('/home/user/chars/out/pim-worried.html', 'w').write(frame_and_bg(pim("worried"), "Pim", "Clockwork sparrow · worried", bg=("#d6e4f0", "#506a8a")))
print("ok")

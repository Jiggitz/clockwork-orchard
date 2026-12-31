import math, random, sys
sys.path.insert(0, '/home/user/concept')
from lib import *
from screens import wrap, pim, bubble, brass_frame, side_panel, music_box_icon, W, H

def underworks():
    s = '''<defs><linearGradient id="earth" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#4a3020"/><stop offset=".4" stop-color="#2e1d14"/><stop offset=".75" stop-color="#1c1210"/><stop offset="1" stop-color="#120b0a"/></linearGradient>
<linearGradient id="skyU" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#f2c88e"/><stop offset="1" stop-color="#f7e2b8"/></linearGradient>
<radialGradient id="pool" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="#e6f3ff"/><stop offset=".5" stop-color="#9dbad6"/><stop offset="1" stop-color="#5f7894" stop-opacity="0"/></radialGradient>
<radialGradient id="furnace" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="#ffcf6a"/><stop offset=".5" stop-color="#e46a2a" stop-opacity=".6"/><stop offset="1" stop-color="#e46a2a" stop-opacity="0"/></radialGradient></defs>'''
    s += '<rect width="1600" height="900" fill="url(#earth)"/>'
    # surface band
    s += '<rect width="1160" height="120" fill="url(#skyU)"/>'
    s += '<path d="M0,110 C200,90 380,100 580,80 C780,60 940,95 1160,90 L1160,140 L0,140 Z" fill="#6f9a5c"/>'
    for i, (x, sc) in enumerate([(160, .55), (330, .7), (560, 1.0), (790, .7), (960, .55)]):
        back, deco, j = tree(x, 98, 150*sc, seed=20+i, season="summer")
        s += "".join(back) + "".join(deco)
    s += '<path d="M0,128 C200,118 400,124 600,112 C800,104 960,122 1160,118 L1160,150 L0,150 Z" fill="#4a3020"/>'
    # strata bands
    labels = []
    strata = [(150, 330, "The Cellars", "#3a2618"), (330, 540, "The Gear Halls", "#2c1c13"), (540, 760, "The Furnace Deep", "#21140f"), (760, 900, "The Heartwood", "#160d0b")]
    for (y0, y1, name, col) in strata:
        s += f'<rect x="0" y="{y0}" width="1160" height="{y1-y0}" fill="{col}"/>'
        s += f'<path d="M0,{y0} C300,{y0-10} 600,{y0+12} 1160,{y0-6}" stroke="#5a3a22" stroke-width="3" fill="none" opacity=".7"/>'
        labels.append((y0, name))
    # caverns
    caves = [(300, 240, 150, 60), (720, 250, 180, 66), (480, 440, 230, 80), (900, 450, 170, 72), (260, 640, 170, 70), (690, 650, 230, 84)]
    for (cx, cy, rx, ry) in caves:
        s += f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="#0c0807" opacity=".75"/>'
        s += f'<ellipse cx="{cx}" cy="{cy+ry*0.55}" rx="{rx*0.9}" ry="{ry*0.3}" fill="#2a1a10" opacity=".9"/>'
    # tile grid fog-of-war: explored vs unexplored
    rnd = random.Random(3)
    for gx in range(0, 1160, 58):
        for gy in range(150, 900, 58):
            explored = (gy < 560 and abs(gx-560) < 420 - (gy-150)*0.25) or (gy < 400)
            if not explored:
                s += f'<rect x="{gx}" y="{gy}" width="58" height="58" fill="#0a0605" opacity="{0.55 + rnd.uniform(0,0.2):.2f}"/>'
            s += f'<rect x="{gx}" y="{gy}" width="58" height="58" fill="none" stroke="#c9a04a" stroke-opacity=".07"/>'
    # roots growing down
    def root(x, y, ang, length, w, depth):
        if depth == 0 or length < 10: return ""
        x2 = x + length*math.cos(ang); y2 = y + length*math.sin(ang)
        mx = (x+x2)/2 + rnd.uniform(-20, 20); my = (y+y2)/2
        r = f'<path d="M{x:.0f},{y:.0f} Q{mx:.0f},{my:.0f} {x2:.0f},{y2:.0f}" stroke="url(#copper)" stroke-width="{w:.1f}" fill="none" stroke-linecap="round"/>'
        r += f'<path d="M{x:.0f},{y:.0f} Q{mx:.0f},{my:.0f} {x2:.0f},{y2:.0f}" stroke="#ffd98a" stroke-opacity=".35" stroke-width="{w*0.3:.1f}" fill="none" stroke-linecap="round" filter="url(#bloom)"/>'
        for k in range(2):
            r += root(x2, y2, ang + rnd.uniform(-0.6, 0.6), length*rnd.uniform(.6, .85), w*0.7, depth-1)
        return r
    for (x, sc) in [(330, .7), (560, 1.0), (790, .7)]:
        s += root(x, 140, math.pi/2, 120*sc, 12*sc, 5)
    # main root reaching to the Gear Halls
    s += '<path d="M560,140 C540,260 600,340 570,470 C560,540 610,560 640,600" stroke="url(#copper)" stroke-width="16" fill="none" stroke-linecap="round"/>'
    s += '<path d="M560,140 C540,260 600,340 570,470 C560,540 610,560 640,600" stroke="#ffe3a0" stroke-opacity=".5" stroke-width="4" fill="none" filter="url(#bloom)"/>'
    s += '<circle cx="640" cy="600" r="16" fill="url(#glow)"/><circle cx="640" cy="600" r="6" fill="#ffe3a0"/>'
    # machines in Gear Halls
    s += gear(470, 440, 64, 18, rot=.1, opacity=.95) + gear(560, 410, 36, 12, rot=.4, opacity=.95) + gear(390, 470, 30, 10, fill="url(#copper)", stroke="#4a2010")
    s += '<rect x="820" y="420" width="160" height="22" rx="10" fill="url(#copper)" stroke="#4a2010"/><rect x="960" y="380" width="22" height="80" rx="8" fill="url(#copper)" stroke="#4a2010"/>'
    # broken steam pump (selected)
    s += '<g filter="url(#shadow)"><rect x="850" y="455" width="90" height="70" rx="8" fill="#3a2a1a" stroke="url(#brass)" stroke-width="3"/>'
    s += gear(895, 490, 22, 10, opacity=.6) + '<path d="M870,470 L920,515" stroke="#c0392b" stroke-width="3" opacity=".6"/></g>'
    s += '<rect x="838" y="443" width="114" height="94" rx="12" fill="none" stroke="#7fe0c4" stroke-width="3" stroke-dasharray="8 6"/>'
    # cellar finds
    s += '<g transform="translate(300,248)"><rect x="-26" y="-18" width="52" height="34" rx="4" fill="#f3e2b8" stroke="#8a6420"/><line x1="-18" y1="-8" x2="18" y2="-8" stroke="#8a6420"/><line x1="-18" y1="0" x2="14" y2="0" stroke="#8a6420"/><line x1="-18" y1="8" x2="10" y2="8" stroke="#8a6420"/></g>'
    s += text(300, 290, "Journal page", 15, "#f0d898", "middle", 600, UI_FONT)
    s += '<circle cx="720" cy="262" r="22" fill="url(#glow)"/>' + gear(720, 262, 14, 8, fill="#9fa7b0", stroke="#3a3f45", spokes=False)
    s += text(720, 300, "Ore vein", 15, "#f0d898", "middle", 600, UI_FONT)
    # Still Pool in Furnace Deep
    s += '<ellipse cx="270" cy="660" rx="140" ry="44" fill="url(#pool)" filter="url(#bloom)"/>'
    rnd2 = random.Random(8)
    for _ in range(16):
        s += gear(270+rnd2.uniform(-150, 150), 640+rnd2.uniform(-60, 40), rnd2.uniform(5, 13), 8, fill="#e6f1fb", stroke="#9fb6cc", spokes=False, opacity=.75)
    s += text(270, 735, "Still Pool", 17, "#cfe3f5", "middle", 700, UI_FONT)
    # furnace
    s += '<circle cx="700" cy="660" r="120" fill="url(#furnace)" opacity=".55"/>'
    s += '<rect x="640" y="610" width="120" height="100" rx="14" fill="#2a1a10" stroke="url(#copper)" stroke-width="4"/><path d="M660,710 L660,650 Q700,620 740,650 L740,710 Z" fill="#120b08"/><path d="M670,710 Q700,670 730,710 Z" fill="#e46a2a" opacity=".6"/>'
    s += text(700, 735, "Ottilie's furnace (cold)", 15, "#f0d898", "middle", 600, UI_FONT)
    # Heartwood door
    s += '<path d="M520,900 L520,830 Q580,780 640,830 L640,900 Z" fill="#0a0605" stroke="url(#brass)" stroke-width="4"/>'
    s += text(580, 870, "V", 26, "#e2b24a", "middle", 700, TITLE_FONT)
    s += '<path d="M520,900 L520,830 Q580,780 640,830 L640,900" fill="none" stroke="#9fc3e6" stroke-opacity=".5" stroke-width="10" filter="url(#soft)"/>'
    for (y0, name) in labels:
        s += f'<rect x="18" y="{y0+14}" width="{len(name)*13+34}" height="34" rx="8" fill="#120b08" fill-opacity=".9" stroke="#c9a04a" stroke-width="1.2"/>'
        s += text(34, y0+38, name, 19, "#f0d898", weight=700, family=TITLE_FONT)
    # Pim lantern
    s += '<circle cx="640" cy="440" r="70" fill="url(#glow)" opacity=".6"/>'
    s += pim(640, 440, .8)
    s += bubble(620, 314, 400, ["Ottilie came this way. Her tools", "are still beside the steam pump."], tail="left")
    # side panel: tile details
    def tile_info(y):
        t = f'<rect x="1215" y="{y}" width="335" height="250" rx="12" fill="#1e130a" fill-opacity=".8" stroke="#7fe0c4" stroke-width="1.5"/>'
        t += text(1235, y+36, "Steam Pump", 25, "#fbefc9", weight=700, family=UI_FONT)
        t += text(1235, y+60, "Broken · The Gear Halls", 16, "#d9c48f", family=UI_FONT)
        lines = ["One of Ottilie's machines. Once", "repaired, it pushes steam up", "through the roots to the orchard."]
        for i, l in enumerate(lines):
            t += text(1235, y+94+22*i, l, 16, "#e8d8b0", family=UI_FONT)
        t += text(1235, y+170, "Repairs to: Sap ×2 on every tree", 16, "#7fe0c4", weight=600, family=UI_FONT)
        t += f'<rect x="1235" y="{y+190}" width="295" height="44" rx="10" fill="url(#brass)" stroke="#5a3b12"/>'
        t += text(1382, y+218, "Repair · 4,200 Rootflow", 18, "#2a1a08", "middle", 700, UI_FONT)
        return t
    def flow(y):
        y += 130
        t = f'<rect x="1215" y="{y}" width="335" height="118" rx="12" fill="#1e130a" fill-opacity=".8" stroke="#8a6a2a" stroke-width="1.5"/>'
        t += text(1235, y+34, "Rootflow", 21, "#fbefc9", weight=700, family=UI_FONT)
        t += text(1530, y+34, "6,880", 21, "#ffd98a", "end", 700, UI_FONT)
        t += text(1235, y+60, "+14 per tick from 3 matured trees", 15, "#d9c48f", family=UI_FONT)
        t += f'<rect x="1235" y="{y+76}" width="295" height="14" rx="7" fill="#120b08" stroke="#8a6a2a"/><rect x="1235" y="{y+76}" width="190" height="14" rx="7" fill="url(#copper)"/>'
        t += text(1235, y+108, "Root reaches the next tile in 0:42", 14, "#bfae84", family=UI_FONT, extra='font-style="italic"')
        return t
    def progress(y):
        y += 128
        t = f'<rect x="1215" y="{y}" width="335" height="100" rx="12" fill="#1e130a" fill-opacity=".8" stroke="#8a6a2a" stroke-width="1.5"/>'
        t += text(1235, y+32, "Still Pools purified", 18, "#fbefc9", weight=700, family=UI_FONT)
        t += text(1530, y+32, "2 of 7", 18, "#cfe3f5", "end", 700, UI_FONT)
        t += text(1235, y+58, "Winter frost above: −20%", 15, "#cfe3f5", family=UI_FONT)
        t += text(1235, y+82, "Machines repaired: 3 of 12", 15, "#d9c48f", family=UI_FONT)
        return t
    def trail(y):
        y += 120
        t = f'<rect x="1215" y="{y}" width="335" height="100" rx="12" fill="#1e130a" fill-opacity=".8" stroke="#8a6a2a" stroke-width="1.5"/>'
        t += text(1235, y+32, "Ottilie's trail", 18, "#fbefc9", weight=700, family=UI_FONT)
        t += text(1530, y+32, "5 of 9 pages", 18, "#ffd98a", "end", 700, UI_FONT)
        t += text(1235, y+60, "Next: reach the Furnace Deep", 15, "#d9c48f", family=UI_FONT)
        t += text(1235, y+84, "Reward: Gilded Music Box", 15, "#7fe0c4", family=UI_FONT)
        return t
    s += side_panel("The Underworks", [tile_info, flow, progress, trail], ["Map", "Machines", "Pools", "Satchel", "Archive"], 0)
    # pocket watch small
    s += pocket_watch(1090, 205, 46, frac=0.35, ring=0.7)
    return s

def ui_sheet():
    s = '<rect width="1600" height="900" fill="#1a110a"/><rect width="1600" height="900" fill="url(#wood)" opacity=".5"/>'
    s += text(800, 62, "Interface pieces", 36, "#fbe6a8", "middle", 700, TITLE_FONT)
    # 1 pocket watch big
    s += brass_frame(40, 100, 360, 470)
    s += pocket_watch(220, 290, 120, frac=0.68, ring=0.42)
    s += text(220, 460, "Ottilie's Pocket Watch", 24, "#fbe6a8", "middle", 700, UI_FONT)
    s += text(220, 488, "Hand: progress to the next Chime", 16, "#d9c48f", "middle", family=UI_FONT)
    s += text(220, 510, "Teal ring: Craft toward Keeper Level", 16, "#7fe0c4", "middle", family=UI_FONT)
    s += text(220, 532, "Lid springs open when it chimes", 16, "#d9c48f", "middle", family=UI_FONT)
    # 2 music boxes
    s += brass_frame(420, 100, 400, 470)
    s += music_box_icon(620, 330, 1.2, "brass", open_=True)
    # floating rewards
    items = [(-120, -150, "Dilation ×3", "#7fe0c4"), (0, -175, "Borrowed Hours", "#ffd98a"), (120, -150, "Sap Tonic", "#f0a050")]
    for dx, dy, lab, col in items:
        s += f'<circle cx="{620+dx}" cy="{330+dy}" r="24" fill="{col}" opacity=".25" filter="url(#soft)"/>'
        s += f'<circle cx="{620+dx}" cy="{330+dy}" r="12" fill="{col}" filter="url(#bloom)"/>'
        s += text(620+dx, 330+dy+34, lab, 15, "#fbefc9", "middle", 600, UI_FONT)
    s += text(620, 430, "Brass Music Box", 24, "#fbe6a8", "middle", 700, UI_FONT)
    s += text(620, 456, "Wind the key, hear its tune, the lid opens", 16, "#d9c48f", "middle", family=UI_FONT)
    tiers = [("Tin", "#b9c1ca"), ("Copper", "#c8763f"), ("Brass", "#d4a443"), ("Gilded", "#f2d27a"), ("Heartwood", "#7a4a2a")]
    for i, (n, c) in enumerate(tiers):
        x = 448 + i*70
        s += f'<rect x="{x}" y="480" width="60" height="40" rx="6" fill="{c}" stroke="#2a1a08"/>'
        s += text(x+30, 540, n, 13, "#e8d8b0", "middle", 600, UI_FONT)
    # 3 Movement
    s += brass_frame(840, 100, 720, 470)
    cx, cy, R = 1060, 335, 190
    s += f'<circle cx="{cx}" cy="{cy}" r="{R}" fill="#20150c" stroke="url(#brass)" stroke-width="6"/>'
    s += f'<circle cx="{cx}" cy="{cy}" r="{R-16}" fill="none" stroke="#c9a04a" stroke-opacity=".4"/>'
    s += gear(cx, cy, 46, 16, rot=.2)
    branches = [("Tinkering", -135, "#e2b24a"), ("Gardening", -45, "#7fcf8a"), ("Timekeeping", 45, "#7fe0c4"), ("Wardcraft", 135, "#9fc3e6")]
    rnd = random.Random(2)
    for name, deg, col in branches:
        a = math.radians(deg)
        pts = []
        for k in range(1, 6):
            rr = 50 + k*25
            off = (k % 2)*0.18 - 0.09
            pts.append((cx + rr*math.cos(a+off), cy + rr*math.sin(a+off)))
        prev = (cx+46*math.cos(a), cy+46*math.sin(a))
        for i, (px, py) in enumerate(pts):
            filled = i < (3 if name in ("Tinkering", "Gardening") else 1)
            s += f'<line x1="{prev[0]:.0f}" y1="{prev[1]:.0f}" x2="{px:.0f}" y2="{py:.0f}" stroke="{col if filled else "#5a4a30"}" stroke-width="3"/>'
            prev = (px, py)
        for i, (px, py) in enumerate(pts):
            filled = i < (3 if name in ("Tinkering", "Gardening") else 1)
            if i == 4:
                s += gear(px, py, 22, 12, fill="url(#brass)" if filled else "#3a2a18", stroke="#c9a04a", spokes=False)
                s += f'<circle cx="{px:.0f}" cy="{py:.0f}" r="8" fill="{col}" opacity="{1 if filled else .35}" filter="url(#bloom)"/>'
            else:
                s += f'<circle cx="{px:.0f}" cy="{py:.0f}" r="11" fill="{"#2a1a0c"}" stroke="#c9a04a" stroke-width="2"/>'
                if filled:
                    s += f'<circle cx="{px:.0f}" cy="{py:.0f}" r="7" fill="{col}" filter="url(#bloom)"/>'
        lx, ly = cx + (R+0)*math.cos(a)*0.0, 0
    for name, (lx, ly, anc) in zip(["Tinkering", "Gardening", "Timekeeping", "Wardcraft"], [(870, 160, "start"), (1250, 160, "end"), (1250, 525, "end"), (870, 525, "start")]):
        col = dict((b[0], b[2]) for b in branches)[name]
        s += text(lx, ly, name, 20, col, anc, 700, UI_FONT)
    # keystone callout
    s += f'<rect x="1290" y="190" width="250" height="280" rx="12" fill="#1e130a" fill-opacity=".85" stroke="#8a6a2a"/>'
    s += text(1310, 228, "The Movement", 25, "#fbe6a8", weight=700, family=TITLE_FONT)
    for i, l in enumerate(["Each Keeper Level gives one", "Jewel. Set a Jewel in a slot", "and that part of the watch", "starts turning.", "", "Keystone · Perpetual Motion:", "the mainspring winds itself."]):
        s += text(1310, 262+24*i, l, 16, "#7fe0c4" if i >= 5 else "#e8d8b0", weight=600 if i >= 5 else 400, family=UI_FONT)
    s += text(1310, 450, "Keeper Level 23 · 4 Jewels free", 15, "#ffd98a", weight=700, family=UI_FONT)
    # 4 Satchel
    s += brass_frame(40, 590, 1520, 290)
    s += text(80, 640, "Pim's Satchel", 28, "#fbe6a8", weight=700, family=TITLE_FONT)
    s += text(80, 668, "Saved boosts, used whenever you like", 16, "#d9c48f", family=UI_FONT)
    sat = [("Time Dilation", "2× speed · 10 min", "dil"), ("Grand Dilation", "5× speed · 30 min", "dil2"), ("Borrowed Hours", "4 hours, right now", "hour"),
           ("Sap Tonic", "+100% Sap · 30 min", "tonic"), ("Frost Ward", "Protects one winter", "ward"), ("Season Key", "Hold or skip a season", "key"), ("Graft Cutting", "Reroll trait choices", "cut")]
    for i, (n, d, kind) in enumerate(sat):
        x = 80 + i*210; y = 700
        s += f'<rect x="{x}" y="{y}" width="190" height="150" rx="12" fill="#1e130a" fill-opacity=".85" stroke="#8a6a2a"/>'
        ix, iy = x+95, y+52
        if kind.startswith("dil"):
            col = "#7fe0c4" if kind == "dil" else "#c9a4ff"
            s += f'<path d="M{ix-12},{iy-28} L{ix+12},{iy-28} L{ix+12},{iy-16} Q{ix+28},{iy-4} {ix+26},{iy+14} Q{ix+20},{iy+30} {ix},{iy+30} Q{ix-20},{iy+30} {ix-26},{iy+14} Q{ix-28},{iy-4} {ix-12},{iy-16} Z" fill="{col}" fill-opacity=".55" stroke="#f3e3a6" stroke-width="2" filter="url(#bloom)"/>'
            s += f'<rect x="{ix-14}" y="{iy-36}" width="28" height="10" rx="3" fill="url(#brass)"/>'
            s += f'<circle cx="{ix}" cy="{iy+8}" r="10" fill="none" stroke="#fff" stroke-opacity=".7"/><line x1="{ix}" y1="{iy+8}" x2="{ix+6}" y2="{iy+2}" stroke="#fff" stroke-width="1.5"/>'
        elif kind == "hour":
            s += f'<path d="M{ix-22},{iy-30} L{ix+22},{iy-30} L{ix+3},{iy} L{ix+22},{iy+30} L{ix-22},{iy+30} L{ix-3},{iy} Z" fill="#fff4d0" fill-opacity=".35" stroke="url(#brass)" stroke-width="3"/>'
            s += f'<path d="M{ix-12},{iy+28} L{ix+12},{iy+28} L{ix},{iy+12} Z" fill="#ffd98a"/><path d="M{ix-14},{iy-26} L{ix+14},{iy-26} L{ix},{iy-8} Z" fill="#ffd98a" opacity=".6"/>'
            s += f'<path d="M{ix+18},{iy-14} L{ix+8},{iy-4} L{ix+16},{iy+2}" stroke="#fff" stroke-width="2" fill="none"/>'
        elif kind == "tonic":
            s += f'<rect x="{ix-10}" y="{iy-30}" width="20" height="14" fill="#8a5a1c"/><path d="M{ix-10},{iy-16} L{ix+10},{iy-16} L{ix+22},{iy+28} L{ix-22},{iy+28} Z" fill="#f0a050" fill-opacity=".8" stroke="#f3e3a6" stroke-width="2" filter="url(#bloom)"/>'
        elif kind == "ward":
            s += f'<circle cx="{ix}" cy="{iy}" r="28" fill="url(#brass)" stroke="#5a3b12" stroke-width="2"/>' + gear(ix, iy, 18, 10, fill="#e6f1fb", stroke="#9fb6cc", spokes=False) + f'<circle cx="{ix}" cy="{iy}" r="6" fill="#ffb84a" filter="url(#bloom)"/>'
        elif kind == "key":
            s += f'<circle cx="{ix-14}" cy="{iy}" r="16" fill="none" stroke="url(#brass)" stroke-width="7"/><rect x="{ix}" y="{iy-4}" width="34" height="8" fill="url(#brass)"/><rect x="{ix+22}" y="{iy+4}" width="6" height="12" fill="url(#brass)"/><rect x="{ix+30}" y="{iy+4}" width="5" height="8" fill="url(#brass)"/>'
            for k, c in enumerate(["#9fd88a", "#f2c94c", "#d8833a", "#9fc3e6"]):
                s += f'<circle cx="{ix-14+10*math.cos(k*math.pi/2):.0f}" cy="{iy+10*math.sin(k*math.pi/2):.0f}" r="3.5" fill="{c}"/>'
        elif kind == "cut":
            s += f'<path d="M{ix-28},{iy+20} Q{ix-6},{iy-6} {ix+24},{iy-24}" stroke="url(#bronze)" stroke-width="9" fill="none" stroke-linecap="round"/>'
            s += leaf(ix+6, iy-12, 22, -60, "#5fbf9a") + leaf(ix-10, iy+4, 18, 200, "#8fd6a8")
        s += text(x+95, y+112, n, 18, "#fbefc9", "middle", 700, UI_FONT)
        s += text(x+95, y+134, d, 14, "#d9c48f", "middle", 500, UI_FONT)
        qty = ["×3", "×1", "×2", "×4", "×1", "×2", "×5"][i]
        s += f'<circle cx="{x+168}" cy="{y+20}" r="15" fill="url(#brass)" stroke="#5a3b12"/>' + text(x+168, y+25, qty, 13, "#2a1a08", "middle", 700, UI_FONT)
    return s

open('/home/user/concept/out/03-underworks.html', 'w').write(wrap(underworks(), "The Underworks"))
open('/home/user/concept/out/04-interface.html', 'w').write(wrap(ui_sheet(), "Interface pieces"))
print("ok")

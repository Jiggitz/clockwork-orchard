import math, random, sys
sys.path.insert(0, '/home/user/concept')
from lib import *

W, H = 1600, 900
FONTS = "https://fonts.googleapis.com/css2?family=Cinzel:wght@500;700&family=Cormorant+Garamond:wght@500;600;700&family=Spectral:wght@400;500;600&display=swap"

def wrap(svg, title):
    return f'''<!DOCTYPE html><html><head><meta charset="utf-8"><title>{title}</title>
<link rel="stylesheet" href="{FONTS}"><style>html,body{{margin:0;background:#000}}svg{{display:block}}</style></head>
<body><svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">{DEFS}{svg}</svg></body></html>'''

def pim(x, y, s=1.0, flip=False):
    sc = f"scale({-s},{s})" if flip else f"scale({s})"
    return f'''<g transform="translate({x},{y}) {sc}" filter="url(#shadow)">
 <path d="M-30,6 L-58,-4 L-54,6 L-60,14 L-30,12 Z" fill="url(#copper)" stroke="#5a2a10"/>
 <ellipse cx="0" cy="0" rx="32" ry="22" fill="url(#brass)" stroke="#5a3b12" stroke-width="1.5"/>
 <path d="M-14,-8 C0,-22 22,-12 18,6 C8,14 -10,12 -14,-8 Z" fill="url(#copper)" stroke="#5a2a10"/>
 {gear(2,0,8,8,fill="#e9c778",spokes=False)}
 <circle cx="26" cy="-18" r="15" fill="url(#brass)" stroke="#5a3b12" stroke-width="1.5"/>
 <path d="M39,-20 L52,-15 L39,-11 Z" fill="#c8862f" stroke="#5a3b12"/>
 <circle cx="30" cy="-21" r="4.5" fill="#1a2a3a"/><circle cx="31.5" cy="-22.5" r="1.6" fill="#bfefff"/>
 <circle cx="30" cy="-21" r="6.5" fill="none" stroke="#f7e3a0" stroke-width="1.2"/>
 <line x1="-4" y1="20" x2="-6" y2="32" stroke="#5a3b12" stroke-width="2.5"/><line x1="8" y1="20" x2="9" y2="32" stroke="#5a3b12" stroke-width="2.5"/>
</g>'''

def bubble(x, y, w, lines, tail="left"):
    h = 26 + 26*len(lines)
    s = f'<g filter="url(#shadow)"><rect x="{x}" y="{y}" width="{w}" height="{h}" rx="14" fill="#f8efd8" stroke="#b58a3a" stroke-width="2"/>'
    tx = x+30 if tail == "left" else x+w-30
    s += f'<path d="M{tx-10},{y+h-1} L{tx-18},{y+h+18} L{tx+8},{y+h-1} Z" fill="#f8efd8" stroke="#b58a3a" stroke-width="2"/><rect x="{tx-12}" y="{y+h-4}" width="22" height="5" fill="#f8efd8"/></g>'
    for i, l in enumerate(lines):
        s += text(x+18, y+34+26*i, l, 19, "#3a2610", family=UI_FONT, weight=500)
    return s

def glasshouse(frost=False):
    col = "#e9d39a" if not frost else "#cfd9e6"
    s = ""
    # arched ribs
    for i in range(9):
        x = 40 + i*140
        s += f'<path d="M{x},900 L{x},250 Q{x},120 {x+70},60" fill="none" stroke="{col}" stroke-opacity=".28" stroke-width="5"/>'
    for yy in (250, 420, 590, 760):
        s += f'<line x1="0" y1="{yy}" x2="1160" y2="{yy}" stroke="{col}" stroke-opacity=".16" stroke-width="3"/>'
    s += f'<path d="M0,250 Q580,-60 1160,250" fill="none" stroke="{col}" stroke-opacity=".35" stroke-width="8"/>'
    return s

def valley(thaw=True, night=False):
    s = ""
    if night:
        s += '<rect width="1600" height="900" fill="url(#skyN)"/>'
    else:
        s += '<rect width="1600" height="900" fill="url(#skyD)"/>'
    far = "#9aa7b4" if not thaw else "#8fa7a0"
    s += f'<path d="M0,560 C200,500 380,520 560,470 C760,420 920,500 1160,450 L1160,900 L0,900 Z" fill="{far}" opacity=".7"/>'
    mid = "#a9b4bd" if not thaw else "#7fa86f"
    s += f'<path d="M0,640 C260,580 420,630 640,590 C860,550 980,620 1160,580 L1160,900 L0,900 Z" fill="{mid}" opacity=".85"/>'
    # thaw ring: green near, grey far edge
    if thaw:
        s += '<path d="M0,700 C200,660 460,690 700,670 C900,650 1040,690 1160,670 L1160,900 L0,900 Z" fill="#5e8f4f"/>'
        # cottages
        for cx, cy in [(180, 650), (240, 662), (930, 640), (1010, 652)]:
            s += f'<rect x="{cx}" y="{cy}" width="34" height="24" fill="#e9dcc0"/><path d="M{cx-4},{cy} L{cx+17},{cy-16} L{cx+38},{cy} Z" fill="#8a4a2a"/><rect x="{cx+13}" y="{cy+10}" width="8" height="14" fill="#5a3a20"/><rect x="{cx+4}" y="{cy+6}" width="6" height="6" fill="#ffd27a"/>'
    else:
        s += '<path d="M0,700 C200,660 460,690 700,670 C900,650 1040,690 1160,670 L1160,900 L0,900 Z" fill="#8c97a3"/>'
        for cx, cy in [(180, 650), (240, 662), (930, 640), (1010, 652)]:
            s += f'<rect x="{cx}" y="{cy}" width="34" height="24" fill="#b9c1ca"/><path d="M{cx-4},{cy} L{cx+17},{cy-16} L{cx+38},{cy} Z" fill="#7d8894"/>'
    return s

def sky_defs():
    return '''<defs><linearGradient id="skyD" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#e9a86a"/><stop offset=".45" stop-color="#f6d29a"/><stop offset="1" stop-color="#f3e4c0"/></linearGradient>
<linearGradient id="skyN" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#0e1a2e"/><stop offset=".55" stop-color="#2a3d5c"/><stop offset="1" stop-color="#55688a"/></linearGradient>
<linearGradient id="floor" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#5a3a22"/><stop offset="1" stop-color="#2a170b"/></linearGradient>
<radialGradient id="frostEdge" cx=".42" cy=".5" r=".75"><stop offset=".55" stop-color="#cfe0ef" stop-opacity="0"/><stop offset=".85" stop-color="#cfe0ef" stop-opacity=".55"/><stop offset="1" stop-color="#e8f2fb" stop-opacity=".9"/></radialGradient>
</defs>'''

def yield_bar(items):
    s = brass_frame(190, 22, 960, 70, 12)
    x = 220
    for name, val, rate, col in items:
        s += f'<circle cx="{x+14}" cy="57" r="13" fill="{col}" stroke="#2a1a08" stroke-width="1.2"/>'
        s += text(x+36, 52, val, 22, "#fbefc9", weight=700, family=UI_FONT)
        s += text(x+36, 74, f"{name} · {rate}", 14.5, "#e0c88e", family=UI_FONT, weight=500)
        x += 186
    return s

def side_panel(title, rows, tabs, active=0, extra=""):
    s = brass_frame(1185, 22, 395, 856, 16)
    s += text(1382, 76, title, 30, "#fbe6a8", "middle", 700, TITLE_FONT)
    s += '<line x1="1225" y1="94" x2="1540" y2="94" stroke="url(#brass)" stroke-width="2"/>'
    y = 118
    for r in rows:
        s += r(y); y += 132
    s += extra
    # tabs
    tw = 355/len(tabs)
    for i, t in enumerate(tabs):
        tx = 1205 + i*tw
        fill = "#e2b24a" if i == active else "#2a1a0c"
        tc = "#2a1a08" if i == active else "#e8d39c"
        s += f'<rect x="{tx+3:.0f}" y="800" width="{tw-6:.0f}" height="58" rx="10" fill="{fill}" stroke="#c9a04a" stroke-width="1.5"/>'
        s += text(f"{tx+tw/2:.0f}", 835, t, 13.5, tc, "middle", 600, UI_FONT)
    return s

def branch_row(name, ring, rate, cost, note, gcol="#e2b24a", frozen=False):
    def f(y):
        s = f'<rect x="1215" y="{y}" width="335" height="118" rx="12" fill="#1e130a" fill-opacity=".75" stroke="{"#9fc3e6" if frozen else "#8a6a2a"}" stroke-width="1.5"/>'
        s += gear(1258, y+44, 26, 12, fill=f"{gcol}")
        s += text(1298, y+36, name, 23, "#fbefc9", weight=700, family=UI_FONT)
        s += text(1298, y+60, f"Ring {ring} · {rate}", 16, "#d9c48f", family=UI_FONT)
        s += text(1232, y+100, note, 15, "#9fc3e6" if frozen else "#bfae84", family=UI_FONT, extra='font-style="italic"')
        s += f'<rect x="1440" y="{y+76}" width="98" height="34" rx="8" fill="url(#brass)" stroke="#5a3b12"/>'
        s += text(1489, y+99, f"Grow · {cost}", 14, "#2a1a08", "middle", 700, UI_FONT)
        return s
    return f

def tree_view(season="autumn"):
    winter = season == "winter"
    s = sky_defs()
    s += valley(thaw=not winter, night=winter)
    if winter:
        # stars
        rnd = random.Random(9)
        for _ in range(70):
            s += f'<circle cx="{rnd.uniform(0,1160):.0f}" cy="{rnd.uniform(0,420):.0f}" r="{rnd.uniform(.6,1.8):.1f}" fill="#fff" opacity="{rnd.uniform(.3,.9):.2f}"/>'
    s += glasshouse(frost=winter)
    # floor
    s += '<rect x="0" y="790" width="1160" height="110" fill="url(#floor)"/>'
    for i in range(12):
        s += f'<line x1="{i*100}" y1="790" x2="{i*100-40}" y2="900" stroke="#2a170b" stroke-width="2" opacity=".6"/>'
    # hatch
    s += f'<ellipse cx="1010" cy="842" rx="78" ry="22" fill="#2a1a0c" stroke="url(#brass)" stroke-width="4"/>'
    s += f'<ellipse cx="1010" cy="842" rx="58" ry="15" fill="none" stroke="#c9a04a" stroke-opacity=".6" stroke-width="1.5"/>'
    s += text(1010, 849, "V", 20, "#e2b24a", "middle", 700, TITLE_FONT)
    s += f'<ellipse cx="1010" cy="842" rx="90" ry="26" fill="url(#glow)" opacity=".5"/>'
    # tree glow
    s += f'<circle cx="560" cy="430" r="380" fill="url(#glow)" opacity="{0.9 if winter else 0.7}"/>'
    pal = ("#5fbf9a", "#8fd6a8", "#e0b24a", "#d8833a", "#3f9f8f") if not winter else ("#9fd0c8", "#b9e0f0", "#7fbfb0")
    back, deco, joints = tree(560, 800, 640, seed=11, palette=pal, season=season)
    # planter
    s += '<path d="M470,800 L650,800 L630,870 L490,870 Z" fill="url(#copper)" stroke="#4a2010" stroke-width="2"/>'
    s += '<rect x="455" y="788" width="210" height="20" rx="6" fill="url(#brass)" stroke="#5a3b12"/>'
    s += "".join(back)
    rnd = random.Random(4)
    for (x, y, w) in joints[:26]:
        s += gear(x, y, max(7, w*0.75), 10, rot=rnd.uniform(0, 1))
    s += "".join(deco)
    # big gears on trunk
    s += gear(560, 690, 34, 14, rot=.2) + gear(602, 650, 20, 10, rot=.5)
    # mainspring winding key
    s += '<g filter="url(#bloom)"><circle cx="520" cy="740" r="12" fill="url(#brass)" stroke="#5a3b12"/><path d="M520,728 C500,716 500,700 520,706 C540,700 540,716 520,728 Z" fill="url(#brass)" stroke="#5a3b12"/></g>'
    s += text(520, 777, "Wind", 15, "#fbefc9", "middle", 600, UI_FONT)
    if not winter:
        # falling fruit + sparkle + petals
        for (fx, fy) in [(420, 610), (700, 560)]:
            s += f'<circle cx="{fx}" cy="{fy}" r="24" fill="url(#glow)"/>' + fruit(fx, fy, 11)
        s += text(700, 596, "+1.2K Fruit", 18, "#5a2a0c", "middle", 700, UI_FONT)
        rnd = random.Random(7)
        for _ in range(22):
            s += f'<ellipse cx="{rnd.uniform(200,1100):.0f}" cy="{rnd.uniform(150,780):.0f}" rx="4" ry="2.5" fill="#ffd6e0" opacity=".75" transform="rotate({rnd.uniform(0,180):.0f} 0 0)"/>'
    else:
        # frost overlay, creeping from edges, gear-shaped crystals
        s += '<rect x="0" y="0" width="1160" height="900" fill="url(#frostEdge)"/>'
        rnd = random.Random(21)
        for _ in range(60):
            side = rnd.random()
            if side < .5:
                x = rnd.choice([rnd.uniform(0, 160), rnd.uniform(1000, 1160)]); y = rnd.uniform(0, 900)
            else:
                x = rnd.uniform(0, 1160); y = rnd.choice([rnd.uniform(0, 110), rnd.uniform(820, 900)])
            r = rnd.uniform(6, 22)
            s += gear(x, y, r, rnd.randint(6, 12), fill="#e6f1fb", stroke="#9fb6cc", spokes=False, opacity=rnd.uniform(.35, .8))
        # frost creeping onto outer branches
        for (x, y, w) in joints[-10:]:
            s += f'<circle cx="{x:.0f}" cy="{y:.0f}" r="22" fill="url(#coldglow)"/>'
        # snow? no: stillness, things frozen mid-fall
        rnd = random.Random(5)
        for _ in range(30):
            s += f'<circle cx="{rnd.uniform(0,1160):.0f}" cy="{rnd.uniform(0,780):.0f}" r="{rnd.uniform(1.5,3):.1f}" fill="#e8f2fb" opacity=".8"/>'
    # Pim
    if not winter:
        s += pim(400, 768, 1.0)
        s += bubble(140, 620, 380, ["The fruit is ripening! Catch the", "falling ones before they hit the floor."])
    else:
        s += pim(400, 768, 1.0)
        s += bubble(140, 594, 395, ["The Stillness is creeping in. Brush", "the frost off the outer branches,", "or set a Frost Ward from my Satchel."])
    # Pocket watch
    s += pocket_watch(95, 150, 62, frac=0.68 if not winter else 0.9, ring=0.42 if not winter else 0.48)
    s += '<rect x="18" y="220" width="156" height="48" rx="10" fill="#2a1a0c" fill-opacity=".85" stroke="#c9a04a"/>'
    s += text(95, 238, "Next Chime", 15, "#fbefc9", "middle", 700, UI_FONT)
    s += text(95, 259, "Thaw the 2nd Ring" if not winter else "Survive the winter", 14, "#e0d2b0", "middle", 500, UI_FONT)
    # season dial
    sx, sy = 1080, 160
    s += f'<circle cx="{sx}" cy="{sy}" r="46" fill="#2a1a0c" stroke="url(#brass)" stroke-width="4" filter="url(#shadow)"/>'
    for i, (c, n) in enumerate([("#9fd88a", "Spring"), ("#f2c94c", "Summer"), ("#d8833a", "Autumn"), ("#9fc3e6", "Winter")]):
        a0 = -math.pi/2 + i*math.pi/2; a1 = a0 + math.pi/2
        s += f'<path d="M{sx},{sy} L{sx+40*math.cos(a0):.1f},{sy+40*math.sin(a0):.1f} A40,40 0 0,1 {sx+40*math.cos(a1):.1f},{sy+40*math.sin(a1):.1f} Z" fill="{c}" opacity=".8"/>'
    ah = -math.pi/2 + (2.6 if not winter else 3.6)*math.pi/2
    s += f'<line x1="{sx}" y1="{sy}" x2="{sx+38*math.cos(ah):.1f}" y2="{sy+38*math.sin(ah):.1f}" stroke="#1a1006" stroke-width="3.5" stroke-linecap="round"/><circle cx="{sx}" cy="{sy}" r="5" fill="url(#brass)"/>'
    s += f'<rect x="{sx-82}" y="{sy+50}" width="164" height="30" rx="10" fill="#2a1a0c" fill-opacity=".85" stroke="#c9a04a"/>'
    s += text(sx, sy+71, ("Autumn" if not winter else "Winter") + " · Year 14", 16, "#fbefc9", "middle", 700, UI_FONT)
    # yield bar
    s += yield_bar([("Gears", "48.2K", "+310/tick", "url(#brass)"), ("Sap", "9.6K", "+84/tick", "#c8862f"),
                    ("Oil", "2.1K", "+22/tick", "#3a2a1a"), ("Blossoms", "640", "+5/tick", "#ffd6e0"), ("Fruit", "1.9K", "autumn" if not winter else "stored", "url(#fruit)")])
    # side panel
    rows = [branch_row("Sap Tap", 14, "84 Sap per tick", "12K", "Next Ring: +12% Sap"),
            branch_row("Refinery", 9, "22 Oil per tick", "31K", "Slowest link in your chain", "#c8862f"),
            branch_row("Bloom", 6, "5 Blossoms per tick", "58K", "Blossoms ripen in autumn", "#ffc2d0", frozen=winter)]
    if winter:
        rows[2] = branch_row("Bloom", 6, "Frozen", "58K", "Frozen: tend it to thaw", "#b9d6ec", frozen=True)
    extra = ""
    y = 118 + 3*132
    extra += f'<rect x="1215" y="{y}" width="335" height="150" rx="12" fill="#2a1a0c" stroke="#e2b24a" stroke-width="2"/>'
    extra += f'<g transform="translate(1262,{y+76})">{music_box_icon(0,0,0.55,"copper")}</g>'
    extra += text(1318, y+44, "Copper Music Box", 22, "#fbefc9", weight=700, family=UI_FONT)
    extra += text(1318, y+70, "From your last Pruning", 16, "#d9c48f", family=UI_FONT)
    extra += f'<rect x="1318" y="{y+92}" width="140" height="40" rx="9" fill="url(#brass)" stroke="#5a3b12"/>'
    extra += text(1388, y+118, "Wind it", 18, "#2a1a08", "middle", 700, UI_FONT)
    extra += f'<rect x="1215" y="{y+166}" width="335" height="80" rx="12" fill="#1e130a" fill-opacity=".75" stroke="#8a6a2a" stroke-width="1.5"/>'
    extra += text(1235, y+198, "Prune the tree", 21, "#fbefc9", weight=700, family=UI_FONT)
    extra += text(1235, y+224, "Ready: +38 Grafts", 16, "#7fe0c4", family=UI_FONT)
    extra += f'<rect x="1440" y="{y+186}" width="98" height="40" rx="9" fill="#3f9f8f" stroke="#c9f0e3"/>'
    extra += text(1489, y+212, "Prune", 17, "#f4fff9", "middle", 700, UI_FONT)
    s += side_panel("The Brass Apple", rows, ["Branches", "Bench", "Movement", "Satchel", "Archive"], 0, extra)
    return s

def music_box_icon(x, y, sc=1.0, tier="brass", open_=False):
    fill = {"copper": "url(#copper)", "brass": "url(#brass)", "gilded": "url(#brass)"}[tier]
    s = f'<g transform="translate({x},{y}) scale({sc})">'
    if open_:
        s += '<circle cx="0" cy="-40" r="90" fill="url(#glow)"/>'
        s += f'<path d="M-62,-30 L62,-30 L56,-92 L-56,-92 Z" fill="url(#wood)" stroke="{fill}" stroke-width="4" transform="skewX(-8)"/>'
    s += f'<rect x="-66" y="-30" width="132" height="76" rx="8" fill="url(#wood)" stroke="{fill}" stroke-width="5"/>'
    s += f'<rect x="-66" y="-30" width="132" height="14" fill="{fill}"/>'
    if not open_:
        s += f'<path d="M-70,-30 Q0,-62 70,-30 Z" fill="url(#wood)" stroke="{fill}" stroke-width="4"/>'
    s += f'<circle cx="0" cy="10" r="14" fill="{fill}" stroke="#2a1a08"/><path d="M-5,10 L5,10 L0,26 Z" fill="#2a1a08"/>'
    s += f'<g transform="translate(74,8)"><rect x="0" y="-4" width="16" height="8" fill="{fill}"/><circle cx="24" cy="0" r="10" fill="none" stroke="{fill}" stroke-width="5"/></g>'
    s += '</g>'
    return s

open('/home/user/concept/out/01-tree-autumn.html', 'w').write(wrap(tree_view("autumn"), "Tree view, autumn"))
open('/home/user/concept/out/02-tree-winter.html', 'w').write(wrap(tree_view("winter"), "Tree view, winter"))
print("ok")

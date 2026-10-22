#!/usr/bin/env python3
"""Parametric pet art for the meditation app: cats + dogs, coats, faces, accessories.
All art shares the viewBox "84 300 180 126" used by the original sleeping cat."""

VIEWBOX = "84 300 180 126"

CAT_COATS = {
    # id: base, stripe (None = no stripes), innerEar, muzzle, nose, patch (calico/tuxedo)
    "ginger":      dict(base="#E8A060", stripe="#C97C3E", innerEar="#F3C9A0", muzzle="#F8E3CC", nose="#C2574A", patch=None),
    "grey-tabby":  dict(base="#A9A6AD", stripe="#7D7A84", innerEar="#E6C9CC", muzzle="#ECE8EC", nose="#C98A93", patch=None),
    "black":       dict(faceInk="#E9DCCD", base="#3E3633", stripe=None,      innerEar="#7A5F5A", muzzle="#5A4F4B", nose="#C98A93", patch=None),
    "snow-white":  dict(outline="#E3D6C8", base="#F7F1EA", stripe=None,      innerEar="#F2CFCF", muzzle="#FFFFFF", nose="#E59AA5", patch=None),
    "calico":      dict(outline="#E3D6C8", base="#F7F1EA", stripe=None,      innerEar="#F2CFCF", muzzle="#FFFFFF", nose="#E59AA5", patch=("#E8A060", "#3E3633")),
    "tuxedo":      dict(faceInk="#E9DCCD", base="#3E3633", stripe=None,      innerEar="#7A5F5A", muzzle="#F7F1EA", nose="#E59AA5", patch="tux"),
}

DOG_COATS = {
    # id: base, shade (tufts/lines), ear, muzzle, nose
    "cream-golden":   dict(outline="#E3CFAE", base="#F5E8CF", shade="#EAD7B2", ear="#E8CFA4", earLine="#D9BC8C", muzzle="#FCF6EA", nose="#3B2A20"),
    "classic-golden": dict(base="#E2AE63", shade="#C98F45", ear="#C98F45", earLine="#AE7633", muzzle="#F0CB8E", nose="#3B2A20"),
    "black-lab":      dict(faceInk="#E9DCCD", outline=None, base="#3A3330", shade="#2B2523", ear="#2B2523", earLine="#1F1A18", muzzle="#4A413D", nose="#1A1514"),
}

INK = "#3B2A20"
CUSHION = "#EBD0B2"


def face(kind, pose, ink=INK):
    """Eyes + mouth. pose: sleeping | awake | happy"""
    if kind == "cat":
        L, R, y = 119, 139, 366
    else:
        L, R, y = 119, 137, 362
    if pose == "sleeping":
        eyes = (f'<path d="M{L} {y} q5 4 10 0" fill="none" stroke="{ink}" stroke-width="2.2" stroke-linecap="round"/>'
                f'<path d="M{R} {y} q5 4 10 0" fill="none" stroke="{ink}" stroke-width="2.2" stroke-linecap="round"/>')
    elif pose == "happy":
        eyes = (f'<path d="M{L} {y+2} q5 -4 10 0" fill="none" stroke="{ink}" stroke-width="2.2" stroke-linecap="round"/>'
                f'<path d="M{R} {y+2} q5 -4 10 0" fill="none" stroke="{ink}" stroke-width="2.2" stroke-linecap="round"/>')
    else:  # awake
        eyes = (f'<circle cx="{L+5}" cy="{y}" r="3.4" fill="{ink}"/><circle cx="{R+5}" cy="{y}" r="3.4" fill="{ink}"/>'
                f'<circle cx="{L+6}" cy="{y-1}" r="1" fill="#FFFFFF"/><circle cx="{R+6}" cy="{y-1}" r="1" fill="#FFFFFF"/>')
    mouth = ""
    if kind == "cat" and pose != "sleeping":
        mouth = f'<path d="M130 380 q4 3 8 0" fill="none" stroke="{ink}" stroke-width="1.6" stroke-linecap="round"/>'
    if kind == "dog" and pose != "sleeping":
        mouth = '<path d="M110 382 q3 7 7 1" fill="#E58A8F" stroke="#C2574A" stroke-width="1"/>'
    return eyes + mouth


def accessory(kind, acc, color):
    """scarf | bandana | beanie | flower-crown | bow | none"""
    if acc == "none":
        return ""
    if acc == "scarf":
        if kind == "cat":
            return (f'<path d="M112 386 Q 134 400 160 388 L160 396 Q 134 408 112 394 Z" fill="{color}"/>'
                    f'<rect x="148" y="392" width="10" height="20" rx="3" fill="{color}"/>')
        return (f'<path d="M122 388 Q 146 400 170 389 L170 397 Q 146 409 122 396 Z" fill="{color}"/>'
                f'<rect x="158" y="394" width="10" height="18" rx="3" fill="{color}"/>')
    if acc == "bandana":
        if kind == "cat":
            return f'<path d="M114 388 Q 136 398 158 389 L 144 408 Z" fill="{color}"/>'
        return f'<path d="M126 389 Q 150 398 170 390 L 158 410 Z" fill="{color}"/>'
    if acc == "beanie":
        if kind == "cat":
            return (f'<path d="M111 352 Q 113 326 136 324 Q 158 326 160 350 Z" fill="{color}"/>'
                    f'<rect x="109" y="346" width="53" height="8" rx="4" fill="#FBF5EE" opacity="0.9"/>'
                    f'<circle cx="136" cy="322" r="6" fill="#FBF5EE"/>')
        return (f'<path d="M114 352 Q 116 326 140 324 Q 164 326 166 350 Z" fill="{color}"/>'
                f'<rect x="112" y="346" width="56" height="8" rx="4" fill="#FBF5EE" opacity="0.9"/>'
                f'<circle cx="140" cy="322" r="6" fill="#FBF5EE"/>')
    if acc == "flower-crown":
        cx0 = 116 if kind == "cat" else 120
        out = f'<path d="M{cx0} 346 Q {cx0+20} 334 {cx0+40} 343" fill="none" stroke="#6B8F4E" stroke-width="2.5" stroke-linecap="round"/>'
        for i, (dx, dy, c) in enumerate([(0, 0, "#F2B5C4"), (10, -6, "#F7D35E"), (20, -8, "#FFFFFF"), (30, -6, "#F2B5C4"), (40, -2, "#F7D35E")]):
            out += f'<circle cx="{cx0+dx}" cy="{346+dy}" r="4.2" fill="{c}"/><circle cx="{cx0+dx}" cy="{346+dy}" r="1.4" fill="#E8A060"/>'
        return out
    if acc == "bow":
        x, y = (153, 340) if kind == "cat" else (124, 344)
        return (f'<path d="M{x} {y} l-9 -6 v12 z" fill="{color}"/><path d="M{x} {y} l9 -6 v12 z" fill="{color}"/>'
                f'<circle cx="{x}" cy="{y}" r="3" fill="{color}"/>')
    raise ValueError(acc)


def cat(coat="ginger", pose="sleeping", acc="scarf", accColor="#8C3B2B"):
    c = CAT_COATS[coat]
    stripes = ""
    if c["stripe"]:
        stripes = "".join(f'<path d="{d}" fill="none" stroke="{c["stripe"]}" stroke-width="5" stroke-linecap="round"/>'
                          for d in ("M172 350 q6 10 0 20", "M192 349 q6 10 0 20", "M211 355 q5 8 0 16"))
    patches = ""
    if isinstance(c["patch"], tuple):
        a, b = c["patch"]
        patches = (f'<ellipse cx="196" cy="364" rx="18" ry="12" fill="{a}"/>'
                   f'<ellipse cx="168" cy="358" rx="10" ry="8" fill="{b}"/>'
                   f'<path d="M216 392 Q 252 388 240 366" fill="none" stroke="{a}" stroke-width="12" stroke-linecap="round"/>')
    head_patch = ""
    if isinstance(c["patch"], tuple):
        head_patch = f'<ellipse cx="147" cy="354" rx="10" ry="8" fill="{c["patch"][0]}"/>'
    tux = ""
    if c["patch"] == "tux":
        tux = '<ellipse cx="152" cy="388" rx="16" ry="10" fill="#F7F1EA"/>'
    ol = f' stroke="{c["outline"]}" stroke-width="1.5"' if c.get("outline") else ""
    tail_ol = f'<path d="M214 392 Q 252 388 240 366 Q 230 354 214 364" fill="none" stroke="{c["outline"]}" stroke-width="15" stroke-linecap="round"/>' if c.get("outline") else ""
    paws = "#F7F1EA" if c["patch"] == "tux" else c["muzzle"]
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="{VIEWBOX}">
<ellipse cx="172" cy="402" rx="80" ry="20" fill="{CUSHION}"/>
{tail_ol}<path d="M214 392 Q 252 388 240 366 Q 230 354 214 364" fill="none" stroke="{c["base"]}" stroke-width="12" stroke-linecap="round"/>
<ellipse cx="180" cy="376" rx="54" ry="30" fill="{c["base"]}"{ol}/>
{patches}{stripes}{tux}
<polygon points="113,354 117,328 135,346" fill="{c["base"]}"/>
<polygon points="139,344 155,326 157,352" fill="{c["base"]}"/>
<polygon points="118,348 120,336 129,345" fill="{c["innerEar"]}"/>
<polygon points="144,343 152,334 153,348" fill="{c["innerEar"]}"/>
<circle cx="135" cy="368" r="26" fill="{c["base"]}"{ol}/>
{head_patch}
<ellipse cx="134" cy="379" rx="12" ry="8" fill="{c["muzzle"]}"/>
{face("cat", pose, c.get("faceInk", INK))}
<polygon points="131,374 137,374 134,378" fill="{c["nose"]}"/>
{accessory("cat", acc, accColor)}
<ellipse cx="160" cy="402" rx="12" ry="7" fill="{paws}"/>
<ellipse cx="184" cy="404" rx="12" ry="7" fill="{paws}"/>
</svg>'''


def dog(coat="cream-golden", pose="sleeping", acc="bandana", accColor="#8C3B2B"):
    c = DOG_COATS[coat]
    ol = f' stroke="{c["outline"]}" stroke-width="1.5"' if c.get("outline") else ""
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="{VIEWBOX}">
<ellipse cx="172" cy="402" rx="80" ry="20" fill="{CUSHION}"/>
<path d="M214 384 C 238 388 256 372 250 350 C 247 340 238 336 231 342 C 228 346 230 350 234 352 C 238 362 232 372 214 372 Z" fill="{c["ear"]}"/>
<ellipse cx="184" cy="376" rx="56" ry="29" fill="{c["base"]}"{ol}/>
<path d="M156 352 q8 -6 16 -2 q8 -6 17 -1 q9 -5 17 1 q8 -3 14 4" fill="none" stroke="{c["shade"]}" stroke-width="3" stroke-linecap="round"/>
<path d="M150 390 q30 10 66 0" fill="none" stroke="{c["shade"]}" stroke-width="3" stroke-linecap="round"/>
<path d="M156 346 Q 172 346 172 364 Q 172 384 162 388 Q 154 382 153 364 Z" fill="{c["ear"]}"/>
<ellipse cx="139" cy="366" rx="29" ry="26" fill="{c["base"]}"{ol}/>
<ellipse cx="117" cy="378" rx="17" ry="11" fill="{c["muzzle"]}"/>
<ellipse cx="103" cy="374" rx="5.5" ry="4.2" fill="{c["nose"]}"/>
<ellipse cx="101.5" cy="372.6" rx="1.6" ry="1" fill="#FFFFFF" opacity="0.7"/>
<path d="M104 379 q6 5 13 2" fill="none" stroke="{INK}" stroke-width="1.6" stroke-linecap="round"/>
{face("dog", pose, c.get("faceInk", INK))}
<path d="M124 352 q4 -3 8 0" fill="none" stroke="{c["shade"]}" stroke-width="2" stroke-linecap="round"/>
<path d="M160 347 Q 176 351 174 371 Q 172 389 161 391 Q 152 385 152 367 Q 152 351 160 347 Z" fill="{c["ear"]}"/>
<path d="M158 359 q4 12 2 26" fill="none" stroke="{c["earLine"]}" stroke-width="2" stroke-linecap="round"/>
{accessory("dog", acc, accColor)}
<ellipse cx="122" cy="398" rx="14" ry="7" fill="{c["muzzle"]}"/>
<ellipse cx="150" cy="404" rx="13" ry="7" fill="{c["muzzle"]}"/>
<path d="M115 398 v3 M121 399 v3" stroke="{c["shade"]}" stroke-width="1.4" stroke-linecap="round"/>
</svg>'''


if __name__ == "__main__":
    import sys, os
    out = sys.argv[1] if len(sys.argv) > 1 else "gallery.html"
    cells = []
    for k in CAT_COATS:
        cells.append((f"cat · {k}", cat(k)))
    for k in DOG_COATS:
        cells.append((f"dog · {k}", dog(k)))
    for p in ("awake", "happy"):
        cells.append((f"cat · {p}", cat("ginger", p)))
        cells.append((f"dog · {p}", dog("cream-golden", p)))
    for a, col in (("beanie", "#3D5A80"), ("flower-crown", None), ("bow", "#E08FA5"), ("scarf", "#3F6E44")):
        cells.append((f"cat · {a}", cat("grey-tabby", "sleeping", a, col)))
        cells.append((f"dog · {a}", dog("cream-golden", "sleeping", a, col)))
    html = ['<!doctype html><meta charset="utf-8"><style>body{margin:0;background:#F4D8C2;display:grid;grid-template-columns:repeat(4,240px);gap:10px;padding:10px;font:12px sans-serif;color:#3B2A20}figure{margin:0;background:#FBF5EE;border-radius:14px;padding:6px;text-align:center}svg{width:228px;height:160px}</style>']
    for t, s in cells:
        html.append(f"<figure>{s}<figcaption>{t}</figcaption></figure>")
    open(out, "w").write("\n".join(html))
    # also write individual SVGs
    d = os.path.join(os.path.dirname(os.path.abspath(out)), "svg")
    os.makedirs(d, exist_ok=True)
    for k in CAT_COATS:
        for p in ("sleeping", "awake", "happy"):
            open(f"{d}/cat-{k}-{p}.svg", "w").write(cat(k, p, "none"))
    for k in DOG_COATS:
        for p in ("sleeping", "awake", "happy"):
            open(f"{d}/dog-{k}-{p}.svg", "w").write(dog(k, p, "none"))

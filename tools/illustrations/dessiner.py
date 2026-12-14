"""Motifs des familles d'Odyssée de l'espace, sur fond transparent : écrit les SVG à côté de ce
fichier. Le fond de la carte vient de la couleur de la famille. Puis, depuis la racine du projet, pour les PNG du pack :

    python tools/illustrations/dessiner.py
    godot --headless -s tools/illustrations/rendre.gd -- <projet>/content/categories
"""

import math
from pathlib import Path

ICI = Path(__file__).parent
BLANC = "#FFFFFF"
FAMILLES = ["fusees", "equipages", "sondes", "observer", "comprendre", "lune", "phenomenes", "imaginaire"]


def fusee():
    haut, bas, ombre = "#F0662F", "#A92B1E", "#F6C3A8"
    nuages = "".join(
        f'<circle cx="{x}" cy="{y}" r="{r}" fill="{BLANC}"/>'
        for x, y, r in [(160, 540, 62), (236, 524, 72), (322, 534, 84), (410, 522, 66), (470, 548, 56)]
    )
    corps = (
        # flamme
        '<path d="M262 410 C250 462 280 486 300 530 C320 486 350 462 338 410 Z" fill="#FFD24A"/>'
        '<path d="M280 410 C274 444 292 458 300 484 C308 458 326 444 320 410 Z" fill="#FFF1B8"/>'
        # ailerons
        f'<path d="M246 300 C196 326 180 372 182 428 L250 396 Z" fill="{BLANC}"/>'
        f'<path d="M354 300 C404 326 420 372 418 428 L350 396 Z" fill="{ombre}"/>'
        # fuselage
        f'<path d="M300 70 C368 122 378 236 354 396 L246 396 C222 236 232 122 300 70 Z" fill="{BLANC}"/>'
        f'<path d="M300 70 C368 122 378 236 354 396 L300 396 Z" fill="{ombre}" opacity="0.6"/>'
        f'<rect x="258" y="394" width="84" height="22" rx="6" fill="{BLANC}"/>'
        # hublot
        f'<circle cx="300" cy="214" r="44" fill="{bas}"/>'
        f'<circle cx="300" cy="214" r="27" fill="{haut}"/>'
        '<path d="M283 205 A20 20 0 0 1 300 194" stroke="#FFFFFF" stroke-width="7" '
        'fill="none" stroke-linecap="round"/>'
    )
    return f'<g transform="translate(0 -34)">{corps}{nuages}</g>'


def lune():
    haut, bas, cratere = "#5B5FB8", "#23255C", "#C9CAEB"
    crateres = "".join(
        f'<circle cx="{x}" cy="{y}" r="{r}" fill="{cratere}"/>'
        f'<path d="M{x - r * .8} {y} A{r * .8} {r * .8} 0 0 1 {x} {y - r * .8}" stroke="#9EA0CF" '
        'stroke-width="6" fill="none" stroke-linecap="round"/>'
        for x, y, r in [(236, 236, 40), (356, 318, 56), (226, 374, 24), (372, 204, 20), (296, 424, 16)]
    )
    terre = (
        f'<circle cx="478" cy="122" r="52" fill="#4FB4E8"/>'
        '<path d="M446 102 C464 86 488 90 486 106 C484 120 464 112 462 128 C458 142 440 128 446 102 Z '
        'M486 138 C500 128 518 132 512 146 C506 162 490 162 486 138 Z" fill="#7BD389"/>'
    )
    return (
        f'<circle cx="290" cy="316" r="168" fill="{BLANC}"/>'
        + crateres
        + terre
    )


def telescope():
    haut, bas, ombre = "#13A6A0", "#0A5566", "#BFE6E4"

    def etoile(x, y, r):
        points = []
        for i in range(8):
            a = i * math.pi / 4 - math.pi / 2
            d = r if i % 2 == 0 else r * 0.28
            points.append(f"{x + d * math.cos(a):.1f},{y + d * math.sin(a):.1f}")
        return f'<polygon points="{" ".join(points)}" fill="#FFD24A"/>'

    pied = (
        f'<path d="M292 362 L204 520 M300 362 L300 524 M308 362 L396 520" stroke="{BLANC}" '
        'stroke-width="22" stroke-linecap="round" fill="none"/>'
    )
    tube = (
        '<g transform="rotate(-34 300 320)">'
        f'<rect x="150" y="288" width="96" height="64" rx="10" fill="{ombre}"/>'
        f'<rect x="232" y="276" width="190" height="88" rx="12" fill="{BLANC}"/>'
        f'<rect x="414" y="262" width="44" height="116" rx="12" fill="{ombre}"/>'
        f'<rect x="104" y="302" width="54" height="36" rx="8" fill="{BLANC}"/>'
        f'<rect x="270" y="276" width="22" height="88" fill="{bas}"/>'
        "</g>"
        f'<circle cx="300" cy="346" r="30" fill="{BLANC}"/>'
        f'<circle cx="300" cy="346" r="11" fill="{bas}"/>'
    )
    saturne = (
        '<g transform="rotate(-18 172 172)">'
        '<circle cx="172" cy="172" r="40" fill="#FFD24A"/>'
        f'<ellipse cx="172" cy="172" rx="70" ry="19" fill="none" stroke="{BLANC}" stroke-width="9"/>'
        '<path d="M134 168 A40 40 0 0 1 210 168 Z" fill="#FFD24A"/>'
        "</g>"
    )
    return pied + tube + saturne + etoile(468, 118, 46) + etoile(392, 78, 20)


def equipages():
    haut, bas, ombre = "#E0457B", "#8E1450", "#F3C3D6"
    casque = (
        # épaules
        f'<path d="M130 600 C136 478 206 432 300 432 C394 432 464 478 470 600 Z" fill="{BLANC}"/>'
        f'<path d="M300 432 C394 432 464 478 470 600 L300 600 Z" fill="{ombre}" opacity="0.55"/>'
        f'<rect x="256" y="496" width="88" height="54" rx="10" fill="{bas}"/>'
        '<circle cx="280" cy="523" r="10" fill="#FFD24A"/><circle cx="318" cy="523" r="10" fill="#5FD0E8"/>'
        f'<rect x="220" y="408" width="160" height="46" rx="20" fill="{ombre}"/>'
        # casque et visière
        f'<circle cx="300" cy="268" r="170" fill="{BLANC}"/>'
        f'<rect x="112" y="234" width="40" height="84" rx="16" fill="{ombre}"/>'
        f'<rect x="448" y="234" width="40" height="84" rx="16" fill="{ombre}"/>'
        '<rect x="180" y="176" width="240" height="186" rx="90" fill="#1B1F45"/>'
        '<path d="M216 248 C220 214 248 198 282 196" stroke="#FFFFFF" stroke-width="16" '
        'fill="none" stroke-linecap="round" opacity="0.85"/>'
        '<circle cx="356" cy="306" r="26" fill="#4FB4E8"/>'
        '<path d="M340 296 C352 284 366 290 362 300 C356 312 342 306 340 296 Z" fill="#7BD389"/>'
    )
    return casque


def sondes():
    haut, bas, ombre = "#2F86D6", "#123E78", "#C4DCF5"

    def panneau(x):
        cases = "".join(
            f'<rect x="{x + 10 + i * 48}" y="{262 + j * 40}" width="40" height="32" rx="4" fill="#1C4F94"/>'
            for i in range(3)
            for j in range(2)
        )
        return f'<rect x="{x}" y="252" width="160" height="92" rx="8" fill="{ombre}"/>' + cases

    satellite = (
        '<g transform="rotate(-24 300 300)">'
        f'<rect x="80" y="291" width="440" height="14" fill="{BLANC}"/>'
        + panneau(58)
        + panneau(382)
        + f'<rect x="244" y="232" width="112" height="136" rx="16" fill="{BLANC}"/>'
        f'<rect x="300" y="232" width="56" height="136" fill="{ombre}" opacity="0.6"/>'
        '<circle cx="300" cy="300" r="26" fill="#FFD24A"/>'
        f'<rect x="293" y="180" width="14" height="56" fill="{BLANC}"/>'
        f'<path d="M238 140 C252 208 348 208 362 140 Z" fill="{BLANC}"/>'
        f'<circle cx="300" cy="134" r="14" fill="#FFD24A"/>'
        "</g>"
    )
    ondes = "".join(
        f'<path d="M{150 - r * .2:.0f} {430 + r * .1:.0f} A{r} {r} 0 0 0 {170 + r * .9:.0f} {450 + r * .9:.0f}" '
        f'stroke="{BLANC}" stroke-width="12" fill="none" stroke-linecap="round" opacity="0.8"/>'
        for r in (28, 62, 96)
    )
    return satellite + ondes


def comprendre():
    haut, bas = "#8E4FC4", "#3E1B66"
    orbites = "".join(
        f'<ellipse cx="300" cy="300" rx="{a}" ry="{a * .56:.0f}" fill="none" stroke="{BLANC}" '
        'stroke-width="7" opacity="0.75"/>'
        for a in (112, 180, 250)
    )

    def astre(a, angle, r, couleur):
        t = math.radians(angle)
        x, y = 300 + a * math.cos(t), 300 + a * .56 * math.sin(t)
        return f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{r}" fill="{couleur}" stroke="{BLANC}" stroke-width="6"/>'

    soleil = '<circle cx="300" cy="300" r="70" fill="#FFD24A"/><circle cx="300" cy="300" r="46" fill="#FFF1B8"/>'
    return (
        '<g transform="rotate(-20 300 300)">'
        + orbites
        + soleil
        + astre(112, 200, 20, "#F0662F")
        + astre(180, 30, 32, "#4FB4E8")
        + astre(250, 222, 40, "#E9A35B")
        + astre(250, 58, 18, "#C9CAEB")
        + "</g>"
    )


def phenomenes():
    haut, bas = "#D9951C", "#6B3F06"
    queue = (
        f'<path d="M352 318 L40 96 C150 120 300 150 446 224 Z" fill="{BLANC}" opacity="0.55"/>'
        f'<path d="M330 372 L70 290 C180 270 300 260 402 228 Z" fill="{BLANC}" opacity="0.4"/>'
        f'<path d="M392 408 L250 150 C330 190 400 210 458 262 Z" fill="{BLANC}" opacity="0.75"/>'
    )
    tete = (
        f'<circle cx="402" cy="358" r="100" fill="{BLANC}"/>'
        '<circle cx="402" cy="358" r="66" fill="#FFF1B8"/>'
        '<circle cx="378" cy="336" r="16" fill="#E9C66A"/><circle cx="424" cy="382" r="24" fill="#E9C66A"/>'
    )
    return queue + tete


def imaginaire():
    haut, bas, ombre = "#3FAE4A", "#145A2B", "#C6EBCB"
    soucoupe = (
        '<path d="M236 362 L150 560 L450 560 L364 362 Z" fill="#FFF1B8" opacity="0.45"/>'
        f'<path d="M188 300 C188 150 412 150 412 300 Z" fill="{ombre}"/>'
        # habitant
        '<path d="M300 186 C356 186 352 238 326 268 C312 286 288 286 274 268 C248 238 244 186 300 186 Z" fill="#7BD389"/>'
        '<ellipse cx="278" cy="232" rx="13" ry="20" transform="rotate(-28 278 232)" fill="#10281A"/>'
        '<ellipse cx="322" cy="232" rx="13" ry="20" transform="rotate(28 322 232)" fill="#10281A"/>'
        f'<ellipse cx="300" cy="326" rx="208" ry="72" fill="{BLANC}"/>'
        f'<path d="M92 326 C92 366 185 398 300 398 C415 398 508 366 508 326 C470 356 390 366 300 366 C210 366 130 356 92 326 Z" fill="{ombre}"/>'
        + "".join(
            f'<circle cx="{x}" cy="{y}" r="15" fill="#FFD24A"/>'
            for x, y in [(150, 328), (222, 346), (300, 352), (378, 346), (450, 328)]
        )
    )
    return soucoupe


DESSINS = [fusee, equipages, sondes, telescope, comprendre, lune, phenomenes, imaginaire]
for nom, dessin in zip(FAMILLES, DESSINS):
    svg = (
        '<svg xmlns="http://www.w3.org/2000/svg" width="600" height="600" viewBox="0 0 600 600">'
        + dessin()
        + "</svg>"
    )
    (ICI / f"{nom}.svg").write_bytes(svg.encode("utf-8"))

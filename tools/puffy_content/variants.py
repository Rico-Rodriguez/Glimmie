"""Two original production boards; no generated or external image inputs."""
from math import sin
from art import at, box, cloud, dot, face, flower, heart, line, oval, shape, star


def court():
    d = box(0, 0, 1200, 900, "F7DFC4")
    d += dot(885, 153, 79, "F8D38A")
    d += oval(63, 544, 453, 239, "B2C29B") + oval(1004, 545, 513, 268, "A8C39C")
    d += box(0, 547, 1200, 353, "CCCF9F")
    # Walkway under the central rose pavilion, expanding into the play space.
    d += shape("M442 538 H757 L1106 900 H111 Z", "EED2AC")
    d += line("M389 600 H821 M340 650 H868 M277 716 H935 M194 801 H1010", "E1BA99", 5)
    d += box(68, 435, 280, 147, "CF9E8B", 8) + box(854, 435, 278, 147, "CF9E8B", 8)
    d += box(70, 432, 278, 22, "F1C6A2", 7) + box(854, 432, 278, 22, "F1C6A2", 7)
    for x in (126, 242, 905, 1024):
        d += box(x-29, 358, 62, 83, "CA8F78", 8)
        d += box(x-36, 351, 75, 26, "E7AB8A", 8)
        d += oval(x, 351, 58, 43, "7FA580")
        for k in (-1, 0, 1):
            d += flower(x+30*k, 334+7*abs(k), 24, "DA8C92", "F4CC82")
    # A sunny, low-contrast pavilion. All structure behind the active apron.
    for x in (430, 769):
        d += box(x-16, 292, 36, 278, "C69891", 5)
        d += box(x-29, 542, 63, 29, "E9BFA7", 6)
        d += box(x-19, 306, 41, 236, "F2CEB2", 5)
    d += shape("M392 311 C470 279 500 216 600 191 C701 215 731 279 809 311 Z", "C88D99")
    d += shape("M413 306 C486 271 511 227 601 205 C681 228 720 273 789 306 Z", "E4A7AD")
    d += box(390, 306, 422, 22, "F2C6B0", 7)
    d += box(585, 171, 30, 36, "CA946F", 9) + dot(600, 167, 18, "F5CC84")
    for x in (63, 1138):
        d += oval(x, 645, 105, 55, "A7BD8F") + oval(x, 667, 134, 51, "B8C897")
    for x, y in [(77,639),(119,656),(1091,647),(1147,631),(94,812),(1112,798)]:
        d += flower(x, y, 16, "EAA3A1", "F5D390")
    return d


def cloud_pasture():
    d = box(0, 0, 1200, 900, "BDDAD9")
    d += dot(890, 128, 76, "F8DB9B")
    for x, y, s in [(90,197,1.7), (305,127,1.55), (1154,209,1.9), (726,281,1.3)]:
        d += cloud(x, y, s, "E0E8DB")
    # Terraced highland pasture, not floating stock or a colorway swap.
    d += oval(53, 465, 427, 242, "91B9AD") + oval(974, 439, 474, 231, "95BAB0")
    d += shape("M0 524 C183 500 305 384 511 451 C721 518 856 378 1200 472 L1200 900 H0 Z", "AAC4A3")
    d += shape("M0 593 C200 566 267 496 502 543 C691 584 933 489 1200 546 L1200 900 H0 Z", "BDCDA0")
    d += shape("M526 487 C557 542 763 526 740 603 C716 679 390 708 439 900 H638 C596 790 930 691 863 596 C810 527 598 521 584 487 Z", "EBD3A6")
    # Old stone gate at the crest: broad recognisable silhouette, grounded.
    d += shape("M434 522 V376 C434 298 551 279 600 279 C650 279 766 301 766 376 V522 H708 V371 C708 327 635 314 600 314 C566 314 492 329 492 371 V522 Z", "B29FA9")
    d += shape("M445 512 V375 C445 306 555 287 600 287 C646 287 755 306 755 375 V512 H722 V371 C722 322 638 304 600 304 C563 304 478 322 478 371 V512 Z", "C9B9BB")
    d += box(421, 506, 85, 23, "A7A2AA", 8) + box(694, 506, 85, 23, "A7A2AA", 8)
    for x, y in [(95,600),(173,730),(1051,668),(1165,631),(1108,806),(69,802)]:
        d += oval(x, y, 43, 11, "A3BC91")
        d += flower(x-10,y-15,14,"E3A4AF","EFD49A") + flower(x+18,y-7,10,"F2DEC0","E1B878")
    for x in (130, 191, 252, 932, 993, 1054):
        d += box(x, 449, 13, 75, "F0DEC0", 4)
    d += box(121, 476, 147, 11, "F0DEC0", 4) + box(922,476,147,11,"F0DEC0",4)
    return d

def stem_shape():
    return line("M49 89 Q58 60 45 33", "67946A", 9) + oval(38,62,17,8,"9CBE89",-27)+oval(64,68,16,8,"8AB487",-35)


def court_dress():
    d = oval(52,34,24,28,"684855") + oval(69,22,15,17,"684855")
    d += shape("M36 52 C22 58 19 72 21 84 L14 92 Q49 106 86 91 L77 78 C72 61 65 55 60 52 Z", "A8799E")
    d += shape("M39 56 C34 72 28 85 25 90 Q47 95 52 80 Q61 97 75 90 L59 55 Z", "DA8DA5")
    d += shape("M20 89 Q40 103 81 91 L85 95 Q50 106 16 94 Z", "F6C3B9")
    d += oval(49,37,20,18,"DDA988")
    d += shape("M29 36 Q29 18 47 17 Q64 16 70 34 Q54 36 46 27 Q41 36 29 36 Z","684855")
    d += shape("M38 22 L37 13 L45 15 L50 7 L56 15 L64 13 L62 22 Z","E9B963")
    d += face(50,38,.65) + heart(49,59,.52,"F8D487")
    return d


def gardener():
    d = oval(50,35,22,21,"996C51") + box(27,51,46,33,"84B8A8",13)
    d += box(28,72,19,22,"628F87",6) + box(54,72,19,22,"628F87",6)
    d += oval(37,88,12,6,"9A705C")+oval(63,88,12,6,"9A705C")
    d += oval(50,35,17,16,"E8B689") + face(49,36,.56)
    d += oval(50,22,33,8,"E7B575") + oval(50,17,22,12,"F1CE92")
    d += box(30,20,39,5,"CC8D81",2) + box(41,62,18,13,"B1D3B3",3)
    return d


def pond_goose():
    d = oval(48,63,33,18,"C4A6A4") + oval(43,58,31,16,"F8EDDA")
    d += shape("M55 62 Q79 52 72 38 Q63 30 66 22 Q75 13 84 20 Q98 35 81 63 Q67 77 55 62 Z","F8EDDA")
    d += shape("M83 29 Q92 24 97 32 Q90 40 83 35 Z","D78B71")
    d += dot(79,27,3,"67485A") + shape("M20 53 Q43 50 59 62 Q34 74 20 53 Z","E8CFC1")
    d += box(66,47,18,5,"DA8B9D",2)
    return d


def songbird():
    d = shape("M28 54 L8 62 L19 69 L8 78 Q28 78 41 64 Z","7699AD")
    d += oval(50,57,31,23,"84AABA") + oval(65,40,23,22,"9AC0C6")
    d += oval(51,57,21,13,"B4D1D2",-12) + dot(70,37,4,"664956")
    d += shape("M84 39 Q97 40 94 47 L83 47 Z","DFA66B") + oval(70,49,6,3,"DDA7AB")
    d += line("M50 76 L47 87 L40 85 M59 76 L57 87 L63 87","A27964",4)
    return d


COURT = {
    "rose-princess": court_dress(),
    "garden-friend": gardener(),
    "ribbon-goose": pond_goose(),
    "court-songbird": songbird(),
    "watering-ewer": (line("M70 57 Q97 49 90 69 Q84 82 72 75","956D80",9)
                       + shape("M32 74 L13 60 L6 33 L17 32 L34 53 Q37 62 32 74 Z","9BABC3")
                       + oval(52,67,27,22,"9FAEC7")+oval(53,49,20,8,"F1D2B8")
                       + oval(53,49,13,5,"846E89")+flower(49,70,15,"E9AFB1","F1CA7C")),
    "garden-boot": (shape("M30 17 Q58 14 69 24 L64 60 Q87 63 89 78 Q85 91 32 88 Q20 84 25 69 Z","7CA994")
                    + box(28,20,41,16,"B9D0AE",5)+shape("M25 78 Q51 85 86 76 L90 85 Q68 96 32 91 Z","977560")
                    + flower(47,55,15,"E7ABA7","F5D181")),
    "rose-basket": (line("M25 55 Q50 9 77 55","AD795F",10) + oval(48,53,33,22,"87A783")
                    + flower(30,47,17,"DF98A0","F5C985")+flower(62,36,20,"D28296","F6CE82")
                    + flower(68,58,16,"EAB0A8","F4CF81")
                    + shape("M14 62 Q51 68 86 62 L75 87 Q52 95 25 87 Z","C0916C")
                    + line("M25 75 Q50 83 77 75 M28 83 Q52 90 74 83","EAC6A4",3)),
    "orchard-key": (oval(38,34,22,26,"D0A573")+oval(38,33,12,14,"8B697B")
                    + line("M49 53 L77 85 M65 72 L76 62 M72 79 L84 70","D0A573",10)
                    + heart(38,36,.75,"EED0A5")),
    "lace-parasol": (line("M54 44 L45 77 Q39 93 26 86","986E62",7)
                      + shape("M8 52 Q20 12 62 19 Q86 24 94 50 Q78 46 71 61 Q54 49 41 60 Q27 47 8 52 Z","DA9EAF")
                      + shape("M23 48 Q31 24 52 21 Q41 37 41 58 Q32 51 23 48 Z","F2C8C6")
                      + shape("M71 58 Q72 35 58 21 Q81 24 89 49 Q79 48 71 58 Z","F2C8C6")
                      + dot(53,18,5,"BD8F72")),
    "tea-cup": (oval(49,80,40,10,"CCA5B7")+oval(50,78,33,7,"F0D2C7")
                  + line("M70 48 Q92 40 87 59 Q82 74 69 67","B88BAD",8)
                  + shape("M20 44 Q51 47 76 43 L69 71 Q48 87 27 72 Z","B79DBE")
                  + oval(48,44,28,8,"EBD1D0")+oval(48,44,22,5,"AD8578")
                  + flower(49,62,12,"F0CFCA","E3B774")),
    "sweet-pea": (stem_shape()+flower(44,32,24,"D89BAA","EFC881")
                  + flower(64,48,19,"D99DAE","F3CF91") + flower(28,48,14,"E5B1B4","F4D189")),
    "jam-tart": (oval(50,55,43,32,"C89B7B")+oval(50,51,37,29,"E4B58D")
                   + oval(50,49,28,22,"CC8291")
                   + line("M32 35 L67 60 M40 30 L73 55 M26 48 L55 68 M63 32 L31 61","EEC7A4",4)
                   + dot(50,43,6,"E4A0A7"))
}


def cloud_unicorn():
    d = shape("M56 52 Q85 26 98 64 Q90 83 78 68 Q86 52 63 67 Z","B38AB9")
    d += oval(55,62,29,20,"F0E4CC") + box(42,68,11,24,"F0E4CC",5) + box(66,66,11,25,"F0E4CC",5)
    d += box(41,85,12,6,"BA99B0",2) + box(66,84,11,6,"BA99B0",2)
    d += oval(37,46,24,26,"AA8FBB") + oval(29,43,23,20,"F7ECD8")
    d += oval(20,52,15,11,"EFC6C6")
    d += shape("M23 34 L20 15 Q34 18 38 34 Z","F0E4CC") + shape("M35 31 L40 7 L49 32 Z","E7B872")
    d += shape("M34 34 Q50 21 53 42 Q49 61 40 56 Q50 38 34 34 Z","BB9BC2")
    d += dot(32,42,3.5,"684A58")+dot(15,53,2.4,"A87683")
    d += star(60,59,9,"E7BA7D")
    return d


def sleepy_foal():
    d = oval(54,65,40,21,"B6A0BE") + shape("M69 54 Q92 34 94 56 Q85 78 69 75 Z","887CAA")
    d += oval(39,61,28,21,"EFE4D1") + oval(29,52,21,20,"A597BE")
    d += oval(24,53,19,17,"F4E8D3") + shape("M15 45 L14 31 Q27 31 29 44 Z","F4E8D3")
    d += shape("M25 42 L29 23 L38 43 Z","DDB57B")+oval(18,64,14,9,"E5B7C2")
    d += line("M22 53 Q26 58 30 52","76566B",2.5)+oval(51,74,19,9,"F4E8D3")
    return d


CLOUD = {
    "sunbeam-unicorn": cloud_unicorn(),
    "sleepy-unicorn": sleepy_foal(),
    "cloud-sheep": (oval(57,58,29,23,"F2E5CF")+dot(38,46,18,"F2E5CF")
                    + dot(63,44,18,"F7EAD1")+dot(75,57,14,"F7EAD1")
                    + box(43,69,10,17,"A88E8F",4)+box(70,68,10,17,"A88E8F",4)
                    + oval(29,54,20,17,"B99C9B") + face(26,54,.45)),
    "sky-kite": (line("M61 51 Q35 73 62 83","AB7894",4)
                 + shape("M49 9 L83 36 L52 75 L17 36 Z","86AEBC")
                 + shape("M49 9 L83 36 L48 40 Z","E7B2AB")
                 + shape("M17 36 L48 40 L52 75 Z","E9B679")
                 + line("M49 11 L51 72 M18 36 L82 36","F8E3BE",3)),
    "puff-cloud": (cloud(50,58,.72,"E5E3DE")+face(51,53,.65)
                  + oval(33,68,11,5,"E6BFC5")+oval(69,68,11,5,"E6BFC5")),
    "cloud-satchel": (shape("M20 36 Q51 22 83 37 L77 76 Q58 95 31 83 Z","8D9CC2")
                      + box(27,38,47,29,"B5B6D1",12)
                      + line("M30 35 Q39 12 58 15 Q69 19 72 37","A484AA",7)
                      + heart(49,57,.9,"EFCE90")+box(44,74,18,7,"8A769B",3)),
    "golden-horseshoe": (shape("M17 25 Q50 11 83 25 L82 52 Q80 86 50 93 Q20 86 18 52 Z","CC9B67")
                          + shape("M31 26 Q53 22 68 27 L68 50 Q66 70 50 74 Q35 69 32 51 Z","F3D599")
                          + shape("M36 26 H63 V49 Q62 64 50 69 Q39 66 37 49 Z","AA8A9E")
                          + dot(25,37,3,"926B79")+dot(74,38,3,"926B79")+dot(50,82,4,"926B79")),
    "hill-bell": (shape("M23 69 Q34 62 34 41 Q34 24 47 20 L47 12 Q53 6 58 13 L58 20 Q71 23 72 44 Q72 62 83 69 Z","E0B376")
                  + oval(53,71,30,9,"B88967")+dot(53,82,8,"BA8B6B")
                  + line("M41 37 Q44 30 49 30","F6D9A0",4)),
    "cloud-pinwheel": (line("M51 49 L44 87","AE8B77",6)
                       + shape("M51 48 L20 21 Q31 4 52 16 Z","B7A6CF")
                       + shape("M51 48 L82 19 Q99 31 83 53 Z","E7ADA9")
                       + shape("M51 48 L78 82 Q62 94 50 73 Z","B8CDA6")
                       + shape("M51 48 L17 77 Q3 66 20 46 Z","ECCA86")+dot(51,48,8,"E1A472")),
    "moon-plum": (oval(50,60,32,29,"B490B5")+oval(40,51,15,12,"D1AFCA")
                  + line("M49 34 Q51 21 59 15","977A65",7)
                  + oval(67,28,16,9,"94B699",-28)+star(62,69,8,"ECC992")),
    "pasture-picnic": (shape("M16 46 Q54 32 86 51 L79 84 Q51 96 24 84 Z","C29574")
                      + oval(51,49,36,13,"E8B68B")
                      + line("M25 48 Q51 10 78 48","AF846B",8)
                      + box(31,50,41,19,"D3A1B1",4)
                      + line("M33 79 Q54 86 76 77","EBC6A1",4)),
    "cloud-cookie": (oval(50,56,42,33,"C39779")+oval(50,52,39,31,"E4BA91")
                      + dot(29,41,6,"AA7A80")+dot(62,34,5,"AA7A80")+dot(70,57,6,"AA7A80")
                      + dot(38,67,5,"AA7A80")+star(51,51,10,"F5D795"))
}

# Suggested centres are separated even on a square pane. Big characters land
# on the walk/pasture, and the floating things move independently.
COURT_ORDER = [
    ("court-songbird", "Court songbird", 17, 13, 19),
    ("lace-parasol", "Rose parasol", 50, 13, 21),
    ("orchard-key", "Orchard key", 83, 13, 18),
    ("watering-ewer", "Watering ewer", 17, 36, 21),
    ("rose-basket", "Basket of roses", 50, 36, 21),
    ("sweet-pea", "Sweet pea blooms", 83, 36, 19),
    ("garden-friend", "Garden friend", 17, 61, 25),
    ("rose-princess", "Rose Court princess", 50, 61, 29),
    ("ribbon-goose", "Ribbon goose", 83, 61, 24),
    ("garden-boot", "Garden boot", 17, 86, 19),
    ("jam-tart", "Jam tart", 50, 86, 19),
    ("tea-cup", "Tea cup and saucer", 83, 86, 20),
]
CLOUD_ORDER = [
    ("sky-kite", "Sky kite", 17, 13, 21),
    ("puff-cloud", "Puff cloud", 50, 13, 21),
    ("hill-bell", "Hill bell", 83, 13, 18),
    ("cloud-pinwheel", "Cloud pinwheel", 17, 36, 19),
    ("golden-horseshoe", "Lucky horseshoe", 50, 36, 20),
    ("cloud-satchel", "Cloud satchel", 83, 36, 20),
    ("cloud-sheep", "Cloud sheep", 17, 61, 23),
    ("sunbeam-unicorn", "Sunbeam unicorn", 50, 61, 30),
    ("sleepy-unicorn", "Sleepy unicorn", 83, 61, 23),
    ("moon-plum", "Moon plum", 17, 86, 19),
    ("pasture-picnic", "Pasture picnic basket", 50, 86, 19),
    ("cloud-cookie", "Star cookie", 83, 86, 19),
]


def add_variants(out, catalog, render):
    """Build the new two boards only; original assets and IDs are never rewritten here."""
    from PIL import Image, ImageFilter
    for name, title, tint, background, pieces, order in (
        ("princess-garden", "Princess Rose Court", "F1D7D6", court, COURT, COURT_ORDER),
        ("unicorn-cloud", "Unicorn Cloud Pasture", "E1E3F1", cloud_pasture, CLOUD, CLOUD_ORDER),
    ):
        folder = out / name
        folder.mkdir(parents=True, exist_ok=True)
        plate = render(background(), 1200, 900, 2).convert("RGB")
        plate.resize((1800, 1350), Image.Resampling.LANCZOS).save(folder / "scene.png")
        stock = []
        assert set(pieces) == {item[0] for item in order}
        for slot, (key, label, x, y, side) in enumerate(order):
            art = render(f'<g transform="translate(15 15)">{pieces[key]}</g>', 130, 130, 6)
            art = art.crop(art.getbbox())
            art.thumbnail((352, 352), Image.Resampling.LANCZOS)
            centered = Image.new("RGBA", (384, 384))
            centered.alpha_composite(art, ((384-art.width)//2, (384-art.height)//2))
            # Same continuous trimmed paper backing as the existing native sheets.
            mask = centered.getchannel("A").filter(ImageFilter.GaussianBlur(6))
            mask = mask.point(lambda p: 255 if p > 17 else 0).filter(ImageFilter.GaussianBlur(.82))
            backing = Image.new("RGBA", centered.size, "#FFFCF4")
            backing.putalpha(mask)
            backing.alpha_composite(centered)
            filename = key + ".png"
            backing.save(folder / filename)
            stock.append(dict(id=slot, label=label, image=f"{name}/{filename}", x=x/100, y=y/100, side=side/100))
        catalog.append(dict(id=name, title=title, sheetColor=tint, columns=2, scene=f"{name}/scene.png", stickers=stock))


def refresh_variants():
    import json
    from build import OUT, render
    manifest = OUT / "catalog.json"
    raw = json.loads(manifest.read_text(encoding="utf8"))
    catalog = [b for b in raw["boards"] if b["id"] not in ("princess-garden", "unicorn-cloud")]
    add_variants(OUT, catalog, render)
    manifest.write_text(json.dumps(dict(version=1, boards=catalog), indent=2) + "\n", encoding="utf8")


if __name__ == "__main__":
    refresh_variants()

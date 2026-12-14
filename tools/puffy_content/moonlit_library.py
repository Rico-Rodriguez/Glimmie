"""Original Moonlit Library board. Run this file alone to rebuild only its PNGs."""
from art import at, box, dot, face, line, oval, shape, star

ID = "moonlit-library"

def plate():
    d = box(0, 0, 1200, 900, "626581")
    d += shape("M0 436 H1200 V900 H0Z", "C9A58F")
    d += shape("M0 517 H1200 V900 H0Z", "DBB59B")
    d += line("M346 512 L220 900 M571 512 L507 900 M751 512 L854 900 M963 512 L1190 900", "CDA78F", 4)
    d += line("M0 526 H1200 M0 584 H1200 M0 696 H1200 M0 842 H1200", "CFAC96", 4)
    # Depth reads from broad nested shapes: wall, jamb, deep blue glass and sill.
    d += shape("M382 433 V246 C382 128 485 74 600 74 C715 74 818 128 818 246 V433Z", "474C6A")
    d += shape("M402 430 V248 C402 140 491 96 600 96 C709 96 798 140 798 248 V430Z", "AB8791")
    d += shape("M426 414 V250 C426 157 507 120 600 120 C693 120 774 157 774 250 V414Z", "4B6389")
    d += shape("M426 318 Q503 291 568 326 Q623 350 681 316 Q728 289 774 324 V414 H426Z", "636E98")
    d += shape("M426 377 Q492 347 536 362 Q607 385 645 352 Q719 315 774 376 V414 H426Z", "7D83A3")
    d += shape("M669 149 C646 182 662 219 692 227 C649 241 622 211 627 182 C630 160 649 148 669 149Z", "F8DB9E")
    for x, y, r in ((482,226,8),(545,170,10),(571,263,8),(708,276,11),(737,210,6),(494,295,5)):
        d += star(x,y,r,"DFD0B6",4,.28)
    d += line("M600 123 V417 M426 316 H773", "B19298", 13)
    d += line("M597 127 V417 M431 310 H769", "D1A8A1", 4)
    d += box(369, 407, 462, 32, "D9AB97", 10) + box(384, 435, 433, 15, "916F83", 7)
    # Low bookshelves leave the rug clear at the board's hand-level.
    d += oval(125,575,120,20,"BA968A") + oval(1076,575,121,20,"BA968A")
    d += shelf(26) + shelf(972)
    d += box(0, 475, 24, 31, "AE8590") + box(1176,475,24,31,"AE8590")
    # Open warm oval rug with quiet stitched edge, no pre-placed hero or props.
    d += oval(604,720,381,112,"BD958A") + oval(604,713,381,111,"AB7F8D")
    d += oval(604,706,366,102,"E5B7A6")
    d += oval(604,705,334,87,"EAC2A9")
    for x, y in ((269,680),(299,661),(340,647),(869,647),(912,663),(943,684),(289,752),(330,775),(880,773),(921,755)):
        d += oval(x,y,9,2.8,"CE9E9A")
    return d

def shelf(x):
    d = box(x+8,285,186,279,"76596B",16) + box(x+19,300,163,248,"553F59",9)
    for y in (369,450,531):
        d += box(x+12,y,179,13,"9A6D78",4)
        for j, c in enumerate(("A77A84","D0A18A","8693A8","B68B9D","A4A98D")):
            h = (39,46,32,48,40)[(j+y//80)%5]
            xx=x+27+j*28
            d += box(xx,y-h,22,h,c,4) + line(f"M{xx+4} {y-10} H{xx+18}","E0B9A3",2)
    d += box(x,279,202,20,"BE918D",6)
    d += box(x+11,550,186,16,"946E7C",5)
    d += box(x+19,560,31,20,"7E6271",5) + box(x+153,560,31,20,"7E6271",5)
    return d

def pages(y=64, edge="764F70", cover="8D6691"):
    d = shape(f"M10 {y-13} Q30 {y-20} 50 {y-8} Q72 {y-20} 90 {y-13} L94 {y+14} Q68 {y+9} 50 {y+21} Q31 {y+10} 6 {y+14}Z", edge)
    d += shape(f"M14 {y-14} Q32 {y-24} 50 {y-10} Q66 {y-24} 86 {y-14} L90 {y+7} Q67 {y+5} 50 {y+16} Q32 {y+5} 10 {y+7}Z","FFF0D0")
    d += line(f"M50 {y-8} V{y+13}", "D9AD90", 2)
    d += star(30,y-1,8,"D79C67",4,.34)+line(f"M61 {y-4} Q71 {y-8} 79 {y-6} M61 {y+3} Q71 {y-1} 80 {y}",cover,2)
    return d

def reader():
    d = oval(50,39,31,30,"513D60")
    d += dot(28,40,13,"513D60") + dot(73,43,14,"513D60")
    d += shape("M34 52 Q17 61 10 88 Q33 98 50 93 Q69 99 90 88 Q80 58 65 52Z","786B9B")
    d += shape("M34 59 Q30 78 22 88 Q38 92 51 88 Q63 93 77 86 L65 58Z","AA8EBD")
    d += oval(50,40,22,19,"B97E60") + face(50,43,.81)
    d += shape("M25 35 Q28 11 50 15 Q73 15 76 36 Q59 38 52 27 Q42 36 25 35Z","513D60")
    d += line("M30 28 Q36 21 43 21","7C597A",4)
    d += shape("M34 19 L32 9 L41 13 L50 1 L57 12 L68 9 L65 20Z","F1BD6F") + dot(50,13,3,"B6668C")
    d += at(pages(64),20,24,.61) + oval(30,64,7,5,"B97E60") + oval(71,65,7,5,"B97E60")
    d += star(21,84,4,"EBCB9C",4,.35)+star(79,85,4,"EBCB9C",4,.35)
    return d

def bunny():
    d = oval(34,28,11,25,"D89784",-14) + oval(62,26,11,25,"EAB098",12)
    d += oval(34,27,5,16,"F4C4AD",-14) + oval(62,26,5,16,"F4C4AD",12)
    d += oval(49,73,31,23,"E5A18A")+oval(49,46,32,24,"F1B79E")
    d += face(49,47,.83) + at(pages(64,"587B87","6996A0"),19,29,.62)
    d += oval(30,76,8,5,"D89285") + oval(69,76,8,5,"D89285")
    return d

def owl():
    d = shape("M16 47 L13 20 L39 31 Q50 26 62 31 L86 20 L84 46 Q98 86 50 92 Q3 88 16 47Z","AD786B")
    d += oval(50,67,28,23,"E3AE89")
    d += dot(37,48,19,"F0CC9F") + dot(63,48,19,"F0CC9F")
    d += face(50,48,1,True) + shape("M44 54 H56 L50 63Z","C68B56")
    d += line("M38 72 q4 4 8 0 M54 72 q4 4 8 0","CC937A",2)
    d += oval(37,87,9,6,"CB925F") + oval(63,87,9,6,"CB925F")
    return d

def cat():
    d = oval(48,63,42,27,"A6879D")
    d += shape("M56 58 L55 29 L73 41 L88 28 Q97 46 92 65 Q86 81 63 78Z","BC97AC")
    d += oval(55,73,26,13,"D6ADBB")+face(75,58,.57,True)
    d += line("M23 56 Q9 74 34 76 Q54 76 52 66","8C718C",6)
    return d

def lantern():
    d = oval(50,23,16,15,"936174")+oval(50,23,9,9,"E9C19B")
    d += shape("M33 31 H67 L81 44 H19Z","AB7582")
    d += box(22,42,56,44,"775879",13)+box(29,48,42,32,"E2A879",8)
    d += shape("M56 51 Q40 60 55 74 Q38 78 38 64 Q38 54 56 51Z","FCE3AA")
    d += box(17,79,66,11,"A46F80",5)
    return d

def stack():
    d = ""
    for i,(x,y,c) in enumerate(((7,66,"8D819F"),(13,50,"BD7C89"),(22,33,"6F9599"))):
        d += box(x,y,86-i*9,22,c,7)+box(x+12,y+5,71-i*9,12,"F5DDC0",3)
        d += line(f"M{x+19} {y+11} h{53-i*9}", "DBB597", 1.5)
    d += star(62,36,6,"F0C879",4,.35)
    return d

def pillow():
    d = star(50,51,43,"957D9D",5,.69)
    d += star(50,48,37,"C292AC",5,.69)
    d += star(50,48,13,"E6B9B7",4,.32)
    d += line("M40 28 Q48 24 55 28", "F3CBD1", 3)
    return d

def teapot():
    d = line("M73 53 Q98 38 94 61 Q92 77 73 72", "8F6080",9)
    d += shape("M31 58 L10 41 L4 45 L18 73 L37 76Z","A86C8E")
    d += oval(50,66,28,21,"B680A0") + oval(50,48,21,9,"D9A7B9") + dot(51,39,7,"956884")
    d += line("M26 63 Q31 54 38 54", "E6B6C0", 4) + star(53,66,11,"F4C889",4,.34)
    return d

def mug():
    d = line("M68 47 Q94 43 89 61 Q85 75 68 69","B7825D",9)
    d += shape("M17 43 H73 L70 76 Q68 88 49 88 Q27 88 23 75Z","D99C6D")
    d += oval(45,43,29,10,"F4C697") + oval(45,43,22,6,"9D6558")
    d += line("M27 53 L31 71", "F4CD9D", 5)+star(52,66,10,"F8D89A")
    return d

def clock():
    d = star(50,50,45,"A8778A",5,.77) + dot(50,50,28,"F6DDB4")
    d += line("M50 37 V50 L62 55","6D5A78",4)
    for x,y in ((50,29),(71,50),(50,71),(29,50)):
        d += dot(x,y,2,"AE7C8A")
    return d

def glasses():
    d = oval(28,56,23,17,"935F84") + oval(72,56,23,17,"935F84")
    d += line("M48 55 Q50 49 53 55 M9 52 L10 43 M90 53 L92 42","935F84",6)
    d += oval(28,56,16,11,"D7CEDD") + oval(72,56,16,11,"D7CEDD")
    d += line("M19 56 L28 48 M61 56 L72 48","F8E2E5",2)
    return d

STICKERS = {
    "moon-reader": reader, "story-bunny": bunny, "library-owl": owl, "sleeping-cat": cat,
    "moon-lantern": lantern, "open-atlas": pages, "book-stack": stack, "velvet-pillow": pillow,
    "plum-teapot": teapot, "honey-mug": mug, "star-clock": clock, "reading-glasses": glasses,
}

ORDER = (
    ("moon-reader", "Moon princess reading", .46, .64, .37),
    ("story-bunny", "Bunny with a storybook", .70, .69, .29),
    ("library-owl", "Library owl", .81, .33, .23),
    ("sleeping-cat", "Curled kitten", .23, .88, .24),
    ("moon-lantern", "Moon lantern", .19, .60, .22),
    ("open-atlas", "Open star atlas", .48, .88, .23),
    ("book-stack", "Stack of storybooks", .88, .81, .24),
    ("velvet-pillow", "Star pillow", .88, .64, .21),
    ("plum-teapot", "Plum teapot", .12, .77, .22),
    ("honey-mug", "Honey mug", .48, .36, .19),
    ("star-clock", "Star clock", .29, .35, .20),
    ("reading-glasses", "Reading glasses", .88, .52, .19),
)

def catalog_entry():
    assert set(STICKERS) == {key for key, *_ in ORDER}
    return dict(id=ID, title="Moonlit Library", sheetColor="E9D8D3", columns=2,
                scene=f"{ID}/scene.png",
                stickers=[dict(id=i,label=label,image=f"{ID}/{key}.png",x=x,y=y,side=side)
                          for i,(key,label,x,y,side) in enumerate(ORDER)])

def build(folder, render):
    from PIL import Image, ImageFilter
    folder.mkdir(parents=True, exist_ok=True)
    render(plate(),1200,900,2).convert("RGB").resize((1800,1350), Image.Resampling.LANCZOS).save(folder/"scene.png")
    for key, draw in STICKERS.items():
        art = render(at(draw(),15,15),130,130,6)
        art = art.crop(art.getbbox())
        art.thumbnail((352,352),Image.Resampling.LANCZOS)
        centered = Image.new("RGBA",(384,384))
        centered.alpha_composite(art,((384-art.width)//2,(384-art.height)//2))
        mask = centered.getchannel("A").filter(ImageFilter.GaussianBlur(6))
        mask = mask.point(lambda p: 255 if p > 17 else 0).filter(ImageFilter.GaussianBlur(.82))
        piece = Image.new("RGBA",centered.size,"#FFFCF4")
        piece.putalpha(mask)
        piece.alpha_composite(centered)
        piece.save(folder/(key+".png"))

if __name__ == "__main__":
    from build import OUT, render
    build(OUT/ID, render)

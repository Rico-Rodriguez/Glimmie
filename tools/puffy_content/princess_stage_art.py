"""Build six actual stage assets, without mutating a catalog or legacy PNG."""
from art import at, box, dot, flower, line, oval, shape, star
from mannequin import court_interior, mannequin, unicorn


def garden(moon):
    sky,starColor,far,near,grass,stone,shadow,trim,flowerColor = (
        ("53688E","F8D791","768BA3","5B8F8C","6B987F","B3AAA9","787F93","F0CB8E","CF91B2")
        if moon else
        ("8DBFCD","F9D079","A1AEA2","7BA287","A6AD73","E8BC90","B68D79","F5CE8D","DF8D99"))
    d=box(0,0,1200,900,sky)
    d+=dot(816,165,79,starColor)
    if moon:
        d+=dot(848,145,71,sky)
        for x,y,r in [(88,71,14),(417,95,10),(523,193,11),(947,88,11),(1118,221,12)]:
            d+=star(x,y,r,starColor,4,.33)
    else:
        for x,y in ((155,117),(486,135),(1091,147)):
            d+=oval(x,y,87,24,"BAD1C8")+oval(x-36,y-11,39,25,"BAD1C8")+oval(x+10,y-16,47,29,"BAD1C8")
    d+=shape("M0 453 Q175 273 353 377 Q498 264 631 385 Q789 251 940 355 Q1097 275 1200 365 V900 H0Z",far)
    d+=shape("M0 504 Q224 398 416 461 Q557 352 709 432 Q936 354 1200 431 V900 H0Z",near)
    d+=shape("M0 557 Q131 531 257 549 Q473 485 639 535 Q845 483 1200 522 V900 H0Z",grass)
    # A long stone terrace winds out toward the viewer to seat the composition.
    d+=shape("M377 566 Q591 521 771 563 Q897 615 1083 900 H105 Q248 655 377 566Z",shadow)
    d+=shape("M392 567 Q607 531 756 565 Q879 616 1053 900 H129 Q277 645 392 567Z",stone)
    for y,l,r in [(595,352,807),(642,308,849),(700,260,899),(769,211,949),(845,164,1002)]:
        d+=line(f"M{l} {y} Q594 {y+13} {r} {y}",shadow,4)
    # Opposite terrace wings deliberately leave the middle playable.
    for x in (100,288,928,1104):
        d+=oval(x,656,71,16,shadow)+box(x-57,561,114,87,shadow,11)
        d+=box(x-67,551,134,30,stone,10)+oval(x,553,53,18,grass)
        for j in (-2,-1,0,1,2):
            d+=flower(x+j*20,529+abs(j)*8,15,flowerColor,trim)
    for x in (54,354,851,1145):
        d+=box(x-8,406,16,153,shadow,6)+box(x-17,401,34,35,shadow,9)
        d+=box(x-11,406,22,21,trim,5)+dot(x,398,8,trim)
    for x,y in ((57,781),(164,713),(1125,758),(1047,818),(60,859),(1147,850)):
        d+=oval(x,y,43,14,near)+flower(x,y-12,15,flowerColor,trim)+flower(x+20,y-6,10,flowerColor,trim)
    return d


def build_stage_assets(out, render):
    from PIL import Image
    for name, moon in (("sun-court", False), ("moon-court", True)):
        folder=out/"stages"/name
        folder.mkdir(parents=True,exist_ok=True)
        for asset, vector, mode in (
                ("base",mannequin(moon,shadow=False),"RGBA"),
                ("dressing",court_interior(moon)+at(unicorn(moon),795,464,3.06,-2 if moon else 0),"RGB"),
                ("stage",garden(moon),"RGB")):
            image=render(vector,1200,900,2)
            image.convert(mode).resize((1800,1350),Image.Resampling.LANCZOS).save(folder/(asset+".png"))


if __name__ == "__main__":
    from build import OUT, render
    build_stage_assets(OUT,render)

"""Third authentic Studio princess and six original wearables per studio."""
from art import at, box, dot, flower, heart, line, oval, shape, star
from mannequin import court_interior

STUDIOS = {
    "sun-court": ("A65F61","DB867E","F4B499","F6CB83","7E554F"),
    "moon-court": ("685B97","9C83C0","CCB7DC","D9D7F1","41395C"),
    "rose-court": ("94477D","C677A6","EFAAC8","F7D39C","5C324F"),
}
TARGETS=((580,548,.40),(580,201,.18),(580,309,.36),(580,708,.20),(745,469,.26),(580,411,.14))


def rose():
    skin, shade, hair, shine="96634C","7F4C43","513648","7F4D61"
    d=line("M539 592 Q541 653 538 690 M620 591 Q618 642 621 690",skin,33)
    d+=oval(532,698,29,12,skin)+oval(628,697,29,13,skin)
    d+=line("M515 414 Q475 459 451 476 M641 415 Q678 459 725 474",skin,28)
    d+=oval(451,476,18,13,skin)+oval(725,475,18,14,skin)
    d+=box(556,344,48,68,shade,20)
    d+=shape("M527 384 Q567 399 582 398 Q619 397 633 382 Q646 409 634 485 Q658 557 653 606 Q578 629 506 606 Q503 549 530 485 Q514 422 527 384Z","B58EAD")
    d+=line("M523 482 Q583 496 638 482 M515 594 Q579 612 644 592","946D9C",7)
    d+=oval(483,305,14,25,shade)+oval(676,305,14,25,shade)
    d+=oval(580,291,97,93,skin)
    d+=shape("M481 300 Q473 283 478 253 Q481 206 521 198 Q542 172 573 185 Q594 173 614 187 Q651 191 672 229 Q692 257 677 297 L664 290 Q659 258 634 245 Q603 245 569 221 Q545 242 519 249 Q495 267 494 299Z",hair)
    d+=line("M491 254 Q501 217 534 210 M553 204 Q570 192 591 200 M618 206 Q648 214 663 239",shine,8)
    for x in (548,612):
        d+=oval(x,302,7,9,"3C3449")+dot(x-2,299,2,"FFF3E6")
        d+=line(f"M{x-8} 287 q8 -5 16 0","62424B",3)
    d+=oval(524,320,13,6,"BB8079")+oval(634,320,13,6,"BB8079")
    d+=shape("M565 328 Q580 341 595 328 Q584 351 565 328Z","6D4051")
    d+=line("M570 330 Q580 336 590 330","F3D3BD",3)
    return d


def wearable(j,p):
    dark,main,light,gold,ink=p
    if j==0:
        d=shape("M506 416 Q518 387 543 400 L580 424 L615 400 Q644 378 656 419 L627 478 Q682 522 740 666 Q721 690 685 691 Q636 713 583 699 Q520 714 476 692 Q445 694 421 666 Q479 530 533 478 Z",dark)
        d+=shape("M517 419 Q532 406 549 418 L580 442 L613 418 Q631 404 646 419 L616 478 Q666 532 725 662 Q688 682 650 681 Q622 696 582 687 Q543 698 505 680 Q467 686 436 664 Q487 544 543 479 Z",main)
        d+=shape("M554 483 Q555 549 485 660 Q541 680 581 639 Q621 679 672 655 Q615 550 606 483 Z",light)
        d+=line("M534 476 Q580 493 626 476 M455 650 Q479 662 506 655 Q537 665 581 636 Q622 666 651 655 Q689 664 704 648",gold,7)
        for x,y in ((529,596),(578,610),(625,596)):
            d+=flower(x,y,13,main,gold)
        return d+heart(581,476,1.09,gold)
    if j==1:
        d=shape("M513 227 Q510 189 532 185 Q548 184 557 194 Q553 165 581 151 Q610 165 605 193 Q619 183 633 186 Q651 190 647 226 Q581 212 513 227 Z",dark)
        d+=shape("M519 218 Q519 190 534 192 Q549 193 565 205 Q560 176 581 160 Q601 175 598 205 Q615 193 630 192 Q641 197 641 219 Q581 209 519 218Z",gold)
        return d+flower(580,190,19,main,light)+dot(535,205,5,main)+dot(627,205,5,main)
    if j==2:
        d=shape("M453 363 Q438 326 452 283 Q445 244 481 217 Q501 172 547 181 Q583 162 612 180 Q653 175 687 214 Q715 238 709 276 Q726 319 706 350 Q712 388 697 413 Q681 436 659 425 Q652 411 668 382 Q688 336 679 308 Q685 271 654 254 Q618 252 579 226 Q548 251 505 251 Q480 274 482 313 Q475 343 499 378 Q520 413 501 429 Q481 434 465 414 Q446 393 453 363Z",ink)
        d+=line("M467 326 Q456 283 479 250 Q493 229 516 216 M634 206 Q678 216 693 274 M476 375 Q484 386 490 406 M687 357 Q689 385 677 405",dark,10)
        return d+flower(480,386,17,main,gold)+flower(683,389,17,main,gold)+dot(493,407,7,light)+dot(673,408,7,light)
    if j==3:
        d=line("M558 705 Q581 719 604 705",dark,8)
        for x,k in ((531,-1),(629,1)):
            d+=oval(x,703,34,20,dark)+oval(x,699,31,16,main)
            d+=flow_for_shoe(x,k,light,gold)
        return d
    if j==4:
        d=line("M696 549 Q749 478 785 419",dark,16)+line("M701 544 Q751 474 786 419",gold,7)
        d+=line("M729 501 Q752 525 756 538 M734 497 Q752 502 774 488",main,9)
        return d+flower(786,410,39,dark,gold)+flower(786,410,32,main,gold)+heart(786,411,.9,light)
    d=line("M533 383 Q545 429 580 439 Q618 430 627 384",dark,8)
    d+=line("M533 383 Q545 429 580 439 Q618 430 627 384",gold,4)
    return d+flower(580,443,16,main,gold)+dot(580,441,4,light)


def flow_for_shoe(x,k,light,gold):
    return flower(x+10*k,698,13,light,gold)+line(f"M{x-11*k} 693 q{10*k} -8 {22*k} -5",light,4)


def build_studio(out,render):
    from PIL import Image,ImageChops,ImageDraw,ImageFilter
    for studio,palette in STUDIOS.items():
        dst=out/"stages"/studio
        stock=dst/"wardrobe"
        stock.mkdir(parents=True,exist_ok=True)
        for slot,(x,y,side) in enumerate(TARGETS):
            n=round(side*900)
            art=at(wearable(slot,palette),n/2-x,n/2-y)
            ink=render(art,n,n,4).resize((384,384),Image.Resampling.LANCZOS)
            a=ink.getchannel("A")
            rim=a.filter(ImageFilter.GaussianBlur(4)).point(lambda x:255 if x>34 else 0).filter(ImageFilter.GaussianBlur(.7))
            top=Image.new("RGBA",ink.size,"#FFFCF3");top.putalpha(rim)
            top.alpha_composite(ink)
            a0,y0,a1,y1=a.getbbox()
            sheen=Image.new("L",ink.size)
            ImageDraw.Draw(sheen).arc((a0+12,y0+10,a1-11,y0+(y1-y0)*.76),194,254,fill=132,width=5)
            tint=Image.new("RGBA",ink.size,"#FFF3DE")
            tint.putalpha(ImageChops.multiply(sheen.filter(ImageFilter.GaussianBlur(2)),a))
            top.alpha_composite(tint)
            top.save(stock/f"{slot+12}.png")
        if studio=="rose-court":
            clean=court_interior(False)
            clean+=oval(1042,730,94,20,"A36D6F")+box(1020,642,47,81,"7C597D",9)
            clean+=oval(1042,644,70,25,"A56D95")+oval(1042,638,69,22,"D692AD")
            clean+=flower(1042,637,17,"ECA1B1","F4C67B")
            for name,art,mode in (("base",rose(),"RGBA"),("dressing",clean,"RGB")):
                render(art,1200,900,2).convert(mode).resize((1800,1350),Image.Resampling.LANCZOS).save(dst/f"{name}.png")


if __name__=="__main__":
    from build import OUT,render
    build_studio(OUT,render)

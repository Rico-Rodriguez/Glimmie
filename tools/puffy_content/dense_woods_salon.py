"""Original physical-book styled board artwork; run directly to refresh only this art."""
from art import at, oval, dot, shape, line, box, star, face, flower
from math import sin
import random

def forest():
    r=random.Random(71)
    d=box(0,0,1200,900,"F2CA79")
    d+=dot(696,185,121,"F6D79A")+shape("M0 499 Q138 287 311 431 Q581 195 785 413 Q1076 222 1200 374 V900 H0 Z","A8B182")
    d+=shape("M0 518 Q144 391 305 481 Q563 323 720 463 Q968 339 1200 457 V900 H0 Z","89A67B")
    def tree(x,y,w,h,branch,pigment,canopy,shine):
        a=''.join(oval(x+k*w*.42,y+abs(k)*h*.04,w*.76,h*.21,canopy) for k in range(-2,3))
        a+=oval(x-w*.29,y-h*.07,w*.75,h*.16,shine)
        a+=shape(f"M{x-w*.15} {y} Q{x-w*.04} {y+h*.52} {x-w*.4} {y+h} Q{x} {y+h*.94} {x+w*.29} {y+h} Q{x+w*.06} {y+h*.50} {x+w*.17} {y} Z",pigment)
        a+=line(f"M{x} {y+h*.63} Q{x+branch*.55} {y+h*.37} {x+branch} {y+h*.25}",pigment,w*.19)
        a+=line(f"M{x-w*.046} {y+h*.25} Q{x+w*.02} {y+h*.55} {x-w*.11} {y+h*.86}",shine,w*.035)
        return a
    for x in (39,123,195,289,365,441,532,625,751,856,945,1020,1125,1195):
        y=r.randint(102,270)
        d+=tree(x,y,44+r.randint(0,24),484-y,r.choice((-28,28)),"7B8070","A2AD81","B5B68A")
    d+=shape("M0 563 Q179 501 329 535 Q445 487 586 516 Q865 428 1200 518 V900 H0Z","83A07B")
    d+=shape("M0 624 Q142 567 303 604 Q466 545 608 574 Q803 471 1200 568 V900 H0Z","98AE60")
    # The brook curves away from the play apron; stepping stones bridge a clearly seated path.
    d+=shape("M823 475 Q888 509 809 546 C664 632 878 670 1003 691 Q1110 722 920 900 H1200 V726 Q1200 638 1030 620 C852 600 841 570 905 539 Q958 502 891 465Z","638E86")
    d+=shape("M847 475 Q911 502 830 551 C704 624 875 649 1011 674 Q1152 725 957 900 H1200 V751 Q1205 658 1022 638 C848 606 809 571 887 530 Q939 500 873 470 Z","8BB3AD")
    d+=shape("M546 480 Q576 523 558 570 C545 617 452 615 449 695 C442 755 520 823 593 900 H383 C303 834 246 758 310 677 C354 617 493 586 506 549 Q515 519 517 486Z","E6C694")
    for x,y,a,b in [(829,571,27,8),(853,589,30,9),(893,606,35,11),(944,620,29,9),(988,638,29,9)]:
        d+=oval(x,y+5,a,b,"6E8C85")+oval(x,y,a,b,"BAC1A1")
    for x,y,s in [(7,-40,2.2),(159,0,1.32),(1123,-29,2.0),(996,10,1.34)]:
        d+=tree(x,y,92*s,320*s,-50 if x>500 else 50,"8D6C5E","78976D","95AA76")
    # A moss hollow and stitched patches of ground frame, rather than fill, the central clearing.
    d+=oval(196,628,119,56,"96A477")+shape("M102 635 Q110 549 179 540 Q239 534 278 637 Z","A98367")+shape("M149 634 Q148 580 185 579 Q220 584 226 635 Z","665F5A")
    d+=shape("M99 609 Q111 547 169 533 Q231 521 278 614 Q244 599 220 593 Q186 554 159 591 Q129 583 99 609 Z","8EA577")
    for i in range(140):
        x=r.randrange(1200); y=r.randrange(518,900)
        if x<284 or x>1050 or (629<x<730 and y<825):
            s=r.randrange(2,10)
            d+=oval(x,y,s*1.9,s*.39,r.choice(("87A175","9CB17D","BBC184","C5BC87")))
            if i%8==0: d+=flower(x,y-7,s+5,r.choice(("E4A2A0","E9C88B","B4A0BB")),"F3D797")
    # Moss cradles, sword ferns and alder roots ring the central landing space.
    for x,y,w,h in [(18,766,151,57),(176,803,90,35),(75,637,104,42),
                    (1114,676,103,37),(1170,743,113,62),(1064,846,115,54)]:
        d+=oval(x,y,w,h,"658E60")+oval(x-9,y-9,w*.91,h*.75,"7EA461")
        for j in range(8):
            tx=x+r.randrange(-int(w*.84),int(w*.84)); ty=y+r.randrange(-int(h*.55),int(h*.28))
            d+=oval(tx,ty,r.randrange(8,21),r.randrange(2,5),"A8B969")
    def fern(x,y,s,flip=False):
        a=line("M0 0 Q11 -37 42 -76","60855B",4)
        for i in range(7):
            xx=3+4.5*i;yy=-12-8*i
            a+=oval(xx-10,yy-8,11-i*.7,3.2,"81AA60",25)+oval(xx+11,yy+1,12-i*.72,3.7,"94B669",-31)
        return at(a,x,y,s,flip=flip)
    for x,y,s in [(23,731,1.5),(157,737,1.1),(74,823,1.4),(227,858,1.4),(1054,746,1.14),(1116,817,1.7),(1192,883,1.58),(1154,617,1.19)]:
        d+=fern(x,y,s,x>1000)+fern(x+19,y+4,s*.8,x<=1000)
    for x,y,flip in [(55,525,False),(1071,543,True)]:
        bark=shape("M-21 -178 Q12 -159 23 -128 Q10 -82 39 -60 Q21 -50 22 -14 Q53 5 87 39 Q54 36 10 23 Q-14 33 -50 43 L-36 17 Q-22 -35 -32 -72 Z","A27455")
        bark+=line("M-14 -159 Q7 -117 -6 -97 Q-21 -74 -8 -49 Q3 -14 -21 14 M17 -100 Q14 -68 28 -58 M15 -13 Q37 3 56 21","BB895B",5)
        bark+=oval(-3,-69,11,18,"795B4D",-12)+oval(-5,-72,6,11,"B27C52",-12)
        d+=at(bark,x,y,1.23,flip=flip)
        d+=line(f"M{x-19} {y-201} Q{x+20} {y-152} {x-9} {y-110} Q{x-34} {y-84} {x-4} {y-45}","668451",6)
        for jj in range(8):
            d+=oval(x-14+15*sin(jj*.8),y-186+jj*17,14,6,"7D9D58",(-1)**jj*34)
    for x,y,w in [(619,239,28),(710,342,17),(545,430,13)]:
        d+=line(f"M{x-w} {y} Q{x-w/2} {y-w*.43} {x} {y} Q{x+w/2} {y-w*.43} {x+w} {y}","827F68",3)
    for x,y,w in [(432,710,28),(459,744,22),(408,782,32),(482,834,24)]:
        d+=oval(x,y,w,8,"D0AD75")+oval(x-2,y-3,w*.87,5,"E8C981")
    # A dressed little brook crossing: boardwalk slats, rope posts and a
    # brook-facing landing. Keep the path in front open for sticker feet.
    d+=shape("M812 665 Q918 650 1058 576 L1091 613 Q944 688 829 705 Z","618073")
    d+=shape("M811 655 Q935 638 1059 572 L1086 605 Q935 684 828 695 Z","A77458")
    d+=shape("M813 650 Q931 632 1059 567 L1083 594 Q939 669 824 684 Z","D2A16B")
    for j in range(11):
        t=j/10
        x=827+224*t; y=651-78*t*t
        d+=line(f"M{x} {y} l15 28","A97B57",3)
    for x,y in [(823,650),(887,636),(978,604),(1058,568)]:
        d+=box(x-5,y-31,10,36,"997055",3)+dot(x,y-31,6,"CE9764")
    d+=line("M823 620 Q855 626 887 606 Q935 605 978 574 Q1020 567 1058 538","B78058",6)
    # Mail nook and a leave-a-pinecone bench give this spread its own story.
    d+=oval(276,581,85,13,"829467")+box(221,541,113,17,"B8875F",5)
    for x in (229,318):
        d+=box(x,554,12,25,"9F7856",4)
    d+=line("M231 550 H326","DBA773",3)
    d+=box(308,451,13,85,"AD7857",4)+box(286,448,58,44,"CB9269",10)
    d+=shape("M279 453 L317 428 L352 452 Z","A96766")+box(302,462,29,8,"805D57",3)
    d+=shape("M308 472 H327 L317 480Z","E9C797")
    for x,y in [(278,568),(309,592),(226,632),(344,615),(690,729),(659,781)]:
        d+=oval(x,y,20,5,"9BA66F")+flower(x-9,y-13,12,"D9A0A2","F5D080")+flower(x+9,y-8,8,"E2B097","F1D08A")
    for x,y,s in [(47,714,1.15),(245,736,.8),(1141,661,1.2),(104,809,.95),(1097,832,.87)]:
        d+=at(box(-6,-3,12,35,"D6BD94",5)+shape("M-35 1 Q-33 -29 0 -33 Q26 -33 35 1 Q3 13 -35 1Z","BC827E")+dot(-12,-12,5,"EBCDB8")+dot(14,-15,4,"EBCDB8"),x,y,s)
    return d

def salon():
    d=box(0,0,1200,900,"F4C8B4")
    d+=box(0,547,1200,353,"D4968F")
    for x in range(0,1400,145):
        d+=shape(f"M{x*.55+205} 547 h8 L{x-80} 900 h-9 Z","CB9A90")
    for y in (600,682,788):
        d+=box(0,y,1200,5,"DFAEA0")
    for x in (61,120,179,238,297,356,415,474,533,592,651,710,769,828,887,946,1005,1064,1123):
        d+=box(x,0,11,509,"EBC3B5")
    d+=box(0,524,1200,24,"BD8D85")+box(0,516,1200,13,"E0AF9B")
    # A long vanity with three scalloped glass arches, not individual app cards.
    for x in (223,525,826):
        d+=shape(f"M{x-107} 409 V236 C{x-107} 92 {x+107} 92 {x+107} 236 V409Z","B38698")
        d+=shape(f"M{x-92} 397 V237 C{x-92} 110 {x+92} 110 {x+92} 237 V397Z","E7ABAE")
        d+=shape(f"M{x-77} 385 V237 C{x-77} 133 {x+77} 133 {x+77} 237 V385Z","B5CDD0")
        d+=shape(f"M{x-53} 347 L{x+28} 212 H{x+49} L{x-34} 347 Z","D3E1D7")
        for i in range(3):
            d+=dot(x-68+68*i,389,7,"F3D193")
    d+=box(79,415,881,99,"A98488",12)+box(81,415,885,17,"F3C29C",8)
    for x in range(90,900,97):
        d+=box(x,443,87,53,"D3A1A3",6)+dot(x+42,464,6,"EAC390")
    for x in (95,279,715,930):
        d+=box(x,507,19,105,"B28C86",6)
    for x,y in ((233,614),(824,619)):
        d+=oval(x,y+18,96,20,"BF958C")+box(x-14,y-60,28,91,"AC828A",7)+oval(x,y+27,54,12,"A8838B")
        d+=oval(x,y-56,73,23,"BD87A0")+oval(x,y-65,74,22,"E4A8B8")
    d+=box(989,313,164,262,"A994A1",16)+box(1003,326,136,232,"DDB8B2",12)
    for y in (401,474,548):
        d+=box(996,y,153,12,"B5899A",4)
        for i,c in enumerate(("A5AAA3","D695AA","E5BA9F","A5A1BB")):
            d+=box(1011+i*30,y-35+i%2*8,20,35-i%2*8,c,5)
    d+=oval(562,759,376,94,"C29297")+oval(562,747,374,92,"D995A6")+oval(562,743,353,75,"E8B2B8")
    d+=line("M256 742 Q319 817 803 790 Q847 778 849 742","F0C1C1",7)
    # Seated glass jars, cotton towels and trailing plants frame the rug.
    for xx in (137,361,663,896):
        d+=oval(xx,414,35,5,"BB8D91")
        d+=box(xx-26,391,53,24,"CF8E9E",6)+box(xx-25,380,46,15,"E4A0AC",5)
        d+=line(f"M{xx-17} 386 h30 M{xx-19} 402 h34","F7BEBD",3)
    for x,y,c in ((93,365,"8DB6AD"),(408,377,"BD88AD"),(635,363,"D9909F"),(881,362,"A08FBF")):
        d+=box(x-12,y,24,50,c,7)+box(x-8,y-8,16,14,"E7B08E",4)+box(x-8,y+17,16,14,"F6C8AC",3)
        d+=line(f"M{x-7} {y+10} v14","F3CBBD",3)
    for x in (34,1167):
        d+=oval(x,813,75,20,"B68482")
        d+=shape(f"M{x-54} 721 H{x+54} L{x+39} 806 Q{x} 821 {x-39} 806Z","B88189")
        d+=oval(x,721,53,14,"DDA1A2")+oval(x,717,40,10,"A47874")
        for j in range(6):
            x2=x+(j-2.5)*22
            d+=line(f"M{x} 721 Q{x2} 681 {x2} {654-j%3*24}","78997D",6)
            d+=oval(x2,665-j%3*24,13,25,"91AC87",(-1)**j*29)
    for x in (99,419,748,1095):
        d+=oval(x,117,69,43,"E9AD9E")
        d+=line(f"M{x} 0 V58","A68083",5)+shape(f"M{x-29} 60 H{x+29} L{x+47} 107 H{x-47}Z","D18FA0")+oval(x,108,46,11,"F7D29F")
    for x,y in ((47,209),(392,236),(691,207),(983,241),(1159,201)):
        d+=star(x,y,13,"E9AB9F",4,.38)+dot(x+13,y+17,3,"E7A49D")
    # Trolley, shampoo chair and waiting pouf live on the floor, not on
    # chrome. Their outlines never obscure the open center contact lane.
    d+=oval(164,764,103,25,"BE8084")
    d+=oval(163,731,91,28,"B9778D")+box(72,699,182,29,"C3839C",14)+oval(163,700,91,24,"E4A2B8")
    d+=line("M101 694 Q159 723 229 695","F0B4C2",4)
    d+=oval(951,770,88,23,"BF7C83")
    d+=box(909,669,100,99,"A87792",13)+box(916,681,87,79,"D99AAE",9)
    d+=box(903,663,111,23,"E4B6B2",8)+box(918,724,82,12,"B47C93",6)
    d+=dot(926,764,13,"896982")+dot(993,764,13,"896982")
    d+=box(926,632,16,36,"9CB0A9",6)+box(930,624,9,11,"D9A491",3)+box(950,641,21,27,"BC85A2",8)
    d+=oval(989,659,18,8,"F2C4AB")
    # Thin woven stripes and playful center details, intentionally below stock contrast.
    for x,y in ((392,731),(442,766),(535,794),(648,797),(717,768),(770,731)):
        d+=star(x,y,11,"EFBCC3",4,.36)
    return d

FOREST = ["Bramble fox","Cloud bunny","Honey bear","Fern fawn","Hazel mouse","Acorn owl","Brook otter","Dapple badger","Mint frog","Lantern moth","Rose snail","Golden beetle","Fly agaric","Pine sprig","Wild strawberry","Moss stone","Acorn","Pear basket","Fern frond","Camp lantern"]
SALON = ["Button stylist","Peach guest","Cinnamon kitten","Peppermint puppy","Bow hair dryer","Ribbon brush","Pink comb","Mint hand mirror","Jelly polish","Peach polish","Lavender cream","Apricot shampoo","Ribbon perfume","Star perfume","Rose hair bow","Lilac hair bow","Powder puff","Makeup compact","Tea mug","Vanity flowers"]
PALETTE = [("B77B76","D7A18F"),("A68AA8","CEA6BC"),("739A8B","9AB4A2"),("B89970","DCBD92"),("A388B0","C4ADD1")]

def critter(i):
    dark,ink=PALETTE[i%5]
    d=oval(50,76,33,21,dark)
    if i in (0,3,7):
        d+=shape("M17 51 L16 15 L38 31 Q50 27 61 31 L85 14 L84 53Z",dark)
    elif i==1:
        d+=oval(36,25,11,24,dark,-10)+oval(62,24,11,24,ink,11)
    elif i==8:
        d+=dot(28,37,16,dark)+dot(72,37,16,dark)
    else:
        d+=dot(28,36,14,dark)+dot(72,36,14,dark)
    if i in (0,6,7):
        d+=shape("M68 72 Q89 48 96 61 Q99 89 74 93 Z",dark)
    if i==3:
        d+=line("M35 29 L32 8 M65 28 L69 8 M31 18 L24 12 M68 19 L75 12","A7856F",4)
    d+=oval(50,54,35 if i!=8 else 41,25,ink)
    if i in (0,7): d+=shape("M18 51 L50 67 L82 50 Q80 77 50 81 Q20 76 18 51Z","F4D5B7")
    if i==5: d+=dot(37,49,13,"EED1A5")+dot(63,49,13,"EED1A5")
    if i==7:d+=line("M29 39 L39 57 M70 39 L61 57","756977",9)
    d+=face(50,54,.93,i in (3,6))
    if i==5:d+=shape("M46 60 H54 L50 68Z","D7A16C")
    d+=oval(34,83,13,9,ink)+oval(66,83,13,9,ink)
    return d+line("M27 48 Q32 40 38 39","F8DAC3",3)

def forest_item(i):
    if i<9:return critter(i)
    if i==9:
        return oval(33,44,24,21,"BA94AE",-25)+oval(68,44,24,21,"D3A2BD",25)+oval(48,55,11,24,"94788D")+oval(32,56,19,15,"E3B3BC")+oval(65,57,18,15,"E3B3BC")+star(33,45,9,"F2CFAD",4,.4)+star(66,45,9,"F2CFAD",4,.4)
    if i==10:
        return oval(50,71,44,16,"94AB91")+dot(42,55,30,"CB99AB")+line("M43 55 q-8 -13 5 -13 q18 12 -1 24 q-26 5 -27 -14","EBC0BB",5)+line("M70 62 l-3 -25 M80 62 l5 -24","8DAB92",4)+dot(67,37,3,"639480")+dot(85,38,3,"639480")
    if i==11:
        return oval(51,55,26,36,"B9847F")+dot(51,28,15,"8D6E7C")+line("M51 39 V83","985F69",4)+dot(41,58,5,"F6C6AB")+dot(62,67,6,"F6C6AB")+dot(60,48,4,"F6C6AB")
    if i==12:
        return box(38,46,24,43,"E5C696",10)+shape("M9 47 Q15 12 50 12 Q86 12 92 46 Q81 62 50 55 Q21 63 9 47Z","BF797B")+dot(28,38,6,"F5D9B8")+dot(51,26,7,"F5D9B8")+dot(72,39,5,"F5D9B8")
    if i in (13,18):
        d=line("M28 87 Q45 72 65 15","658C76",7)
        for k in range(5):
            x,y=36+k*5,76-k*12
            d+=oval(x-9,y-6,14,5,"92AA83",30)+oval(x+10,y,15,5,"88A183",-32)
        return d+ (oval(68,38,11,18,"AF866C",25) if i==13 else oval(67,17,6,13,"A5B885",31))
    if i==14:
        return shape("M13 44 Q17 22 47 31 Q77 18 87 44 Q82 78 50 94 Q19 80 13 44Z","D49089")+shape("M50 38 L25 23 L43 21 L53 10 L59 22 L77 26Z","80A380")+''.join(dot(x,y,2.7,"F4D6A2") for x,y in ((36,52),(51,57),(67,51),(42,70),(60,71)))
    if i==15:
        return shape("M9 75 Q11 50 29 44 Q32 23 56 24 Q82 26 90 53 Q99 77 81 85 H25 Z","9BA69A")+oval(45,49,26,16,"A9B48D",-8)+oval(65,41,13,10,"BEC28F")
    if i==16:
        return oval(52,60,25,30,"CE9D75")+oval(50,41,30,17,"A77668")+line("M48 31 Q54 15 62 16","98745E",8)+oval(60,63,7,13,"E8BB8B",-15)
    if i==17:
        return line("M29 56 Q31 16 51 20 Q71 19 73 56","AB8065",8)+oval(44,49,13,16,"C8B477")+oval(64,47,12,15,"9CB38B")+shape("M17 53 H86 L74 84 Q51 92 28 84Z","BB8D70")+line("M29 66 H74 M36 75 H66","DDB38A",5)
    return box(23,34,54,54,"A87868",10)+box(30,42,40,34,"EBC382",8)+line("M35 39 V27 Q49 11 66 27 V39","A87868",8)+star(50,59,14,"FFF1B3",4,.38)

def salon_item(i):
    dark,ink=PALETTE[(i+1)%5]
    if i in (2,3):return critter(i+1)+at(shape("M-15 0 L-6 -7 L0 -2 L6 -7 L15 0 L6 7 L0 2 L-6 7Z","B17691"),50,79)
    if i in (0,1):
        return oval(50,41,33,31,dark)+box(26,65,48,28,ink,12)+oval(50,48,26,23,"F1C6A4" if i==0 else "C38773")+shape("M22 49 Q18 18 50 17 Q76 18 78 49 Q56 45 49 34 Q40 48 22 49Z",dark)+face(50,50,.95)+flower(71,31,10,"EAB0AB","F5D29D")
    if i==4:
        return shape("M13 29 H73 Q90 33 87 51 Q83 63 65 63 H57 L66 91 H46 L37 61 H20 Q11 57 13 29Z",dark)+box(19,34,57,19,ink,8)+dot(73,44,6,"F3CC9E")
    if i in (5,6):
        d=box(43,46,13,43,dark,7)
        for k in range(6): d+=box(23+9*k,15+k%2*4,6,29,ink,3)
        return d+box(18,31,62,23,dark,8)+line("M26 39 H73","F4CCAF",4)
    if i in (7,16,17):
        d=oval(50,43,34,28,dark)+oval(50,43,27,22,ink)+line("M36 43 L52 30","F8E4D1",5)
        return d +(box(44,65,13,25,dark,6) if i==7 else oval(50,68,33,15,"DCB7AC"))
    if i in (12,13):
        d=box(38,17,24,27,dark,6)+oval(50,62,35,29,ink)
        d+=oval(44,53,16,8,"F2CCCD",-25)
        return d+(star(51,64,16,"FFE0B0",5,.52) if i==13 else at(shape("M-24 -13 L0 -7 L24 -13 L19 13 L0 7 L-19 13Z","B77491"),50,64))
    if i in (8,9,10,11):
        d=box(34,14,32,26,dark,6)+shape("M27 35 H73 L84 56 V81 Q81 91 70 92 H30 Q17 88 17 78 V56 Z",ink)
        return d+box(32,52,36,25,"F4D5BA",4)+star(50,65,9,dark,4,.36)+line("M23 64 V76","F3D4C6",4)
    if i in (14,15):
        return shape("M9 27 Q30 24 48 43 Q69 25 91 27 L85 66 Q65 69 57 55 L76 85 L57 87 L50 68 L42 88 L25 84 L39 55 Q28 66 15 65Z",ink)+box(41,39,18,22,dark,7)
    if i==18:
        return line("M72 42 Q98 40 89 63 Q83 78 69 70",dark,7)+shape("M16 40 H75 L69 75 Q65 87 46 87 Q28 87 22 75Z",ink)+oval(45,40,28,8,"F2CBA9")+oval(45,40,22,5,dark)+star(49,65,10,"F1D6A4",4,.4)
    return box(26,51,48,39,ink,9)+line("M47 59 L39 18 M55 57 L65 23",dark,6)+flower(38,22,19,"D596AB","F7D392")+flower(67,25,15,"DC9D95","F6CF88")

def build_dense(out, render):
    from PIL import Image, ImageChops, ImageDraw, ImageFilter
    entries=[]
    for key,title,tint,plate,labels,sprite in (("fern-brook","Fern Brook Forest","DED8B8",forest,FOREST,forest_item),("bonbon-salon","Bonbon Salon","F1D3C8",salon,SALON,salon_item)):
        folder=out/key
        folder.mkdir(parents=True,exist_ok=True)
        render(plate(),1200,900,2).convert("RGB").resize((1800,1350),Image.Resampling.LANCZOS).save(folder/"scene.png")
        stock=[]
        for i,label in enumerate(labels):
            name=label.lower().replace(" ","-")+".png"
            a=render(at(sprite(i),13,13),126,126,5)
            a=a.crop(a.getbbox())
            a.thumbnail((347,347),Image.Resampling.LANCZOS)
            center=Image.new("RGBA",(384,384))
            center.alpha_composite(a,((384-a.width)//2,(384-a.height)//2))
            ink_alpha=center.getchannel("A")
            m=ink_alpha.filter(ImageFilter.GaussianBlur(6))
            m=m.point(lambda x:255 if x>17 else 0).filter(ImageFilter.GaussianBlur(.75))
            cut=Image.new("RGBA",(384,384),"#FFFDF8")
            cut.putalpha(m);cut.alpha_composite(center)
            # A broad soft reflected pool follows each silhouette's upper side.
            # Clip to its ink, so die-cut holes and clear edges remain intact.
            x0,y0,x1,y1=ink_alpha.getbbox()
            light=Image.new("L",(384,384))
            width,height=x1-x0,y1-y0
            ImageDraw.Draw(light).ellipse((x0+width*.12,y0+height*.10,
                                           x0+width*.68,y0+height*.31), fill=84)
            ImageDraw.Draw(light).rounded_rectangle((x0+width*.22,y0+height*.12,
                                                       x0+width*.43,y0+height*.16),
                                                      radius=7,fill=144)
            light=ImageChops.multiply(light.filter(ImageFilter.GaussianBlur(6)),ink_alpha)
            white=Image.new("RGBA",(384,384),"#FFF4DC")
            white.putalpha(light);cut.alpha_composite(white)
            cut.save(folder/name)
            stock.append(dict(id=i,label=label,image=f"{key}/{name}",x=round(.11+(i%5)*.195,3),y=round(.16+(i//5)*.225,3),side=.16))
        entries.append(dict(id=key,title=title,sheetColor=tint,columns=4,scene=f"{key}/scene.png",stickers=stock))
    return entries

if __name__=="__main__":
    import json
    from build import OUT,render
    print(json.dumps(build_dense(OUT,render),indent=2))

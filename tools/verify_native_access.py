#!/usr/bin/env python3
"""Read-only access inventory for an immutable native revision, not accessibility certification.

From the repository root: python3 -B tools/verify_native_access.py --revision HEAD
Add --sites for every lexical candidate with file:line, --parse for optional tree-sitter.
No device, Xcode, network, build products, private save files or working-tree sources needed.
"""
import argparse
from collections import Counter
import io
import math
import re
import subprocess

BASE = 'de97061f9f8f0357507d4cde1827e7fab6e34df4'
ROOMS = ('DressUp', 'PetVet', 'Bakery', 'IceCream', 'Pizza', 'Garden', 'Spa',
         'Aquarium', 'PotionLab', 'Salon', 'Tidy', 'Fairies')
# Landscape point envelopes: assumed symmetric outer edge and home-indicator reservations,
# not values obtained from an attached device. Also exercise the full (zero inset) envelope.
CASES = [
    ('SE', 667, 375, 0, 0), ('notched', 812, 375, 44, 21),
    ('phone', 844, 390, 47, 21), ('island', 852, 393, 59, 21),
    ('plus', 932, 430, 59, 21), ('tablet', 1024, 768, 0, 0),
    ('mini', 1133, 744, 0, 20), ('tablet11', 1194, 834, 0, 20),
    ('tablet13', 1366, 1024, 0, 20),
]
TOKENS = {
    'control': r'\b(?:[A-Za-z_0-9]*Button|Toggle|Slider|Stepper|TextField|Picker|Menu|Link|ShareLink|NavigationLink|StationTile|GameTile|GameDockTile|[A-Za-z_0-9]*Chip)\s*[(\{]',
    'gesture': r'\b(?:onTapGesture|onLongPressGesture|TapGesture|LongPressGesture|DragGesture|MagnificationGesture|RotationGesture|onDrop|draggable|dropDestination|touchesBegan|touchesMoved|touchesEnded|touchesCancelled|onMoveCommand)\b',
    'semantic': r'\b(?:accessibilityLabel|accessibilityHint|accessibilityValue|accessibilityAddTraits|accessibilityRemoveTraits|accessibilityAction|accessibilityActions|accessibilityAdjustableAction|accessibilityRepresentation|accessibilityElement|accessibilityChildren)\b',
    'focus': r'\b(?:accessibilitySortPriority|accessibilityFocused|AccessibilityFocusState|accessibilityHidden|accessibilityRespondsToUserInteraction)\b',
    'motion': r'\b(?:accessibilityReduceMotion|isReduceMotionEnabled|reduceMotion)\b',
    'type': r'\b(?:dynamicTypeSize|ScaledMetric|preferredFont|relativeTo|adjustsFontForContentSizeCategory)\b',
}

def git(*args, data=None):
    return subprocess.check_output(['git', *args], input=data)

def records(rev):
    paths = git('ls-tree', '-r', '--name-only', rev, '--', 'App/Sources', 'Tests').decode().splitlines()
    names = [p for p in paths if p.endswith('.swift') and 'coloring' not in p.lower()]
    stream = io.BytesIO(git('cat-file', '--batch', data=''.join(rev+':'+p+'\n' for p in names).encode()))
    result = {}
    for name in names:
        _, kind, size = stream.readline().split()
        assert kind == b'blob'
        result[name] = stream.read(int(size)).decode()
        assert stream.read(1) == b'\n'
    return result

def surface(path):
    if '/Drawer/' in path:
        return 'Home'
    if path.endswith('/StickerBook.swift'):
        return 'StickerBook'
    if path.endswith('/TreasureShop.swift'):
        return 'TreasureShop'
    if '/Games/' in path and path.split('/')[3] in ROOMS:
        return path.split('/')[3]
    return 'Shared'

def inventory(files, verbose):
    counters = {}
    patterns = {k:re.compile(v) for k,v in TOKENS.items()}
    for path, src in sorted(files.items()):
        if path.startswith('Tests/'):
            continue
        name = surface(path)
        counts = counters.setdefault(name, Counter())
        for i, line in enumerate(src.splitlines(), 1):
            # Explicit lexical inventory: wrappers may repeat, and a single Swift
            # site can generate many separate controls or only decorative content.
            line = line.partition('//')[0]
            for kind, pattern in patterns.items():
                for match in pattern.finditer(line):
                    counts[kind] += 1
                    if verbose:
                        print('%s:%d' % (path,i), name, kind, match[0].strip(' ({'))
    print('surface', *TOKENS)
    for name in (*ROOMS, 'Home', 'StickerBook', 'TreasureShop', 'Shared'):
        c = counters[name]
        assert c['control'] + c['gesture'] > 0, name
        print(name, *(c[k] for k in TOKENS))
    print('total', *(sum(c[k] for c in counters.values()) for k in TOKENS))
    reg = files['App/Sources/Drawer/GameRegistry.swift']
    active = re.findall(r'^\s*(\w+)Game\.entry\b',reg,flags=re.M)
    assert all(('Potion' if r == 'PotionLab' else r) in active for r in ROOMS)
    return len(active)

def contrast(theme):
    tokens = dict(re.findall(r'static let (\w+)\s*=\s*Color\(hex:\s*0x([0-9a-fA-F]{6})\)',theme))
    def luminance(token):
        def linear(v):
            x=v/255
            return x/12.92 if x <= .04045 else ((x+.055)/1.055)**2.4
        return sum(linear(v)*k for v,k in zip(bytes.fromhex(tokens[token]),(.2126,.7152,.0722)))
    for first, second in [('ink','cream'),('ink','oat'),('cocoa','cream'),('ink','lemon'),
                          ('ink','lilac'),('ink','mint'),
                          ('cream','lilac'),('cream','mint'),('blush','cream'),('ledge','oat')]:
        dark, light=sorted(map(luminance,(first,second)))
        print('solid-pair',first,second,'%.2f:1'%((light+.05)/(dark+.05)))

def grid(drawer,n,w,h):
    # Conservative 90-point header reserve (nominal 64 + 18 padding).
    vals=dict(re.findall(r'static let (\w+): CGFloat = ([0-9.]+)',drawer))
    pad,label,maximum,minimum=(float(vals[k]) for k in ('verticalPadding','labelHeight','maxTile','minFitTile'))
    for compact in (False,True):
        xgap,ygap,gutter=(10,10,12) if compact else tuple(float(vals[k]) for k in ('columnSpacing','rowSpacing','sidePadding'))
        best=0
        for cols in range(1,n+1):
            rows=math.ceil(n/cols)
            tile=math.floor(min((w-gutter*2-xgap*(cols-1))/cols,
                                (h-90-pad*2-ygap*(rows-1))/rows-label,maximum))
            if tile >= (44 if compact else minimum):
                best=max(best,tile)
        if best:
            return best
    raise AssertionError('fixed-height drawer model requires scrolling')

def geometry(files,n):
    chrome=files['App/Sources/Shared/GameChrome.swift']
    drawer=files['App/Sources/Drawer/DrawerView.swift']
    rail=files['App/Sources/Games/StationRail.swift']
    # Stop rather than silently using an outdated source model.
    for needle in ('width: CGFloat = 1024','height: CGFloat = 834','size.height / GameChromeLayout.height'):
        assert needle in chrome, needle
    for needle in ('max(48, min(96, 108 * map.scale))','wideSide + 28','max(48, 80 * map.scale)',
                   '10 : 9 * map.scale','7 : 6 * map.scale','x: 389, y: 51'):
        assert needle in rail, needle
    for needle in ('compact ? 10 : Self.columnSpacing','compact ? 10 : Self.rowSpacing',
                   'compact ? 12 : Self.sidePadding','compact ? 44 : minFitTile'):
        assert needle in drawer, needle
    print('viewport box scale nominal64 rail side min-edge-margin tile')
    for label,width,height,edge,bottom in CASES:
        for inset in (False,True):
            w,h=(width-edge*2,height-bottom) if inset else (width,height)
            scale=min(w/1024,h/834)
            ox,oy=(w-1024*scale)/2,(h-834*scale)/2
            wide=max(48,min(96,108*scale))
            vertical=ox>=wide+28
            side=wide if vertical else max(48,80*scale)
            gap=10 if vertical else 9*scale
            inset_pad=7 if vertical else 6*scale
            length=side*4+3*gap+2*inset_pad
            short=side+2*inset_pad
            if vertical:
                margin=min((ox-short)/2,(h-length)/2)
            else:
                margin=min(oy+51*scale-short/2,(389-164)*scale-length/2,(600-389)*scale-length/2)
            assert margin>0 and side>=48,(label,w,h,margin)
            print(label+('/safe' if inset else '/full'),'%dx%d'%(w,h),'%.3f'%scale,'%.1f'%(64*scale),
                  'V' if vertical else 'H','%.1f'%side,'%.1f'%margin,grid(drawer,n,w,h))

def photos(files):
    writers=[p for p,v in files.items() if not p.startswith('Tests/') and 'UIImageWriteToSavedPhotosAlbum(' in v]
    calls=[p for p,v in files.items() if not p.startswith('Tests/') and 'PhotoSaver.save(' in v]
    assert len(writers)==1 and writers[0].endswith('/PhotoSaver.swift'),writers
    assert {p.split('/')[-1] for p in calls}=={'GalleryView.swift','SalonGame.swift'},calls
    src=files[writers[0]]
    assert 'authorization.consume()' in src and 'completion' in src
    print('Photos writer and call-site files:',*writers,*calls)

def ordered(src,*fragments):
    at=0
    for f in fragments:
        found=src.find(f,at)
        assert found>=0, 'missing or out of order: '+f
        at=found+len(f)

def durability(files):
    # Guard important ordering properties without pretending to simulate a kill.
    shared='App/Sources/Shared/'
    purse=files[shared+'Coins.swift']
    ordered(purse,'func earnOnce(', 'receipts.contains(receipt)', 'updated.receipts',
            'guard commit(updated)', 'balance = updated.balance', 'animatePayment(')
    ordered(purse,'func buy(_ id: String, price: Int, persist:', 'updated.balance -= price',
            'updated.owned =', 'updated.unseenTreasures =','guard persist(updated)',
            'balance = updated.balance', 'owned.insert(id)')
    store=files[shared+'GameStorage.swift']
    ordered(store,'func writeAtomically','appendingPathExtension("previous")',
            'data.write(to: url, options: .atomic)')
    book=files[shared+'StickerBook.swift']
    if 'func checkpoint(' in book:
        ordered(book, 'func checkpoint(', 'GameStorage.save(snapshot', 'found = nextFound',
                'unseen = nextUnseen', 'presentFind(')
    print('Source order: receipt, combined purchase and primary replacement checked.')
    for name,src in sorted(files.items()):
        if not name.startswith('App/Sources/Games/'):
            continue
        for i,line in enumerate(src.splitlines(),1):
            if re.search(r'Coins\.shared\.earn(?:Once|Deferred)?\(',line):
                print('review-reward',name+':'+str(i),line.strip()[:85])

def journals(files,baseline):
    # For hand-coded save models, a stored property alone is not enough: the
    # garden's pending awards previously existed only in memory. Check both
    # directions where an explicit encoder is present, not just CodingKeys.
    targets={
        'Salon/SalonWorld.swift':'SalonVisit',
        'Garden/GardenModel.swift':'GardenSave',
        'Aquarium/AquariumModel.swift':'AquaSave',
        'PotionLab/PotionModel.swift':'PotionSave',
        'Fairies/FairiesModel.swift':'FairiesSave',
        'Spa/SpaSim.swift':'SpaSave',
        'PetVet/PetVetModel.swift':'VetClinicSave',
        'Pizza/PizzaSim.swift':'PizzaSave',
        'IceCream/IceCreamModel.swift':'ICSave',
        'Bakery/BakeryModel.swift':'BakerySave',
        'Tidy/UnpackingModel.swift':'UnpackingSave',
    }
    for filename,name in targets.items():
        src=files['App/Sources/Games/'+filename]
        # Only top-level save structs and their own extensions. Do not merge
        # unrelated nested structs or assume a room with no journal pays twice.
        blocks=re.findall(r'^(?:struct|extension)\s+'+name+r'\b.*?^\}',src,re.M|re.S)
        assert blocks, name
        body='\n'.join(blocks)
        fields=set(re.findall(r'^    (?:var|let)\s+(pending\w*)\s*:',body,re.M))
        if not baseline:
            required={'GardenSave':{'pendingFarmstandAwards','pendingStickerIDs'},
                      'AquaSave':{'pendingAwards','pendingStickerIDs'},
                      'ICSave':{'pending'},'SalonVisit':{'pendingCredit'},
                      'VetClinicSave':{'pendingRewards'},'PizzaSave':{'pendingPayout'},
                      'BakerySave':{'pendingSales'},
                      'PotionSave':{'pendingPayouts','pendingFinds'}}
            assert required.get(name,set())<=fields,(name,fields)
        keys=re.search(r'enum CodingKeys[^{]*\{([^}]+)\}',body)
        missing=[]
        for field in sorted(fields):
            if keys and not re.search(r'\b'+field+r'\b',keys[1]):
                missing.append(field+':key')
            for method in ('init(from','func encode(to'):
                if method not in body:
                    continue
                part=body.split(method,1)[1].split('\n    }',1)[0]
                if not re.search(r'forKey:\s*\.'+field+r'\b',part):
                    missing.append(field+':'+method)
        print('journal review',name,','.join(sorted(fields)) or 'no pending* field',missing)
        if missing and not (baseline and name=='GardenSave'):
            raise AssertionError((name,missing))
    # Classic and Shuffle derive the recovery identity from the level + seed;
    # Unpacking uses room identity instead of a pending* property.
    if baseline:
        return
    for file in ('TidyWorld.swift','UnpackingWorld.swift'):
        assert 'Coins.shared.earnOnce(' in files['App/Sources/Games/Tidy/'+file]

def candidate(files):
    dress='App/Sources/Games/DressUp/'
    writer=files[dress+'PhotoSaver.swift']
    ordered(writer,'guard authorization.consume()', 'authorizationStatus(for: .addOnly)',
            'permission == .denied', 'permission == .restricted', 'SaveTarget {',
            'UIImageWriteToSavedPhotosAlbum(')
    ordered(files[dress+'CaregiverPhotoGate.swift'],'guard !used','used = true',
            'onDismiss:', 'pending = nil','action?()')
    assert 'func checkpoint(' in files['App/Sources/Shared/StickerBook.swift']
    assert not [p for p,v in files.items() if p.startswith('App/Sources/') and
                re.search(r'\b(?:UIActivityViewController|ShareLink|PHAssetCreationRequest)\b',v)]
    chrome=files['App/Sources/Shared/GameChrome.swift']
    for expr in ('ceil(minimum / max(scale, 0.1))','ceil(7 / max(scale, 0.1))'):
        assert expr in chrome,expr
    for label,width,height,edge,bottom in CASES:
        scale=min((width-edge*2)/1024,(height-bottom)/834)
        projected_side=max(64,math.ceil(44/scale))*scale
        projected_gap=max(14,math.ceil(7/scale))*scale
        assert projected_side>=44 and projected_gap>=7,label
    print('Candidate guards: access gate, add-only denial, sticker checkpoint and chrome arithmetic.')

def parse(files):
    from tree_sitter_language_pack import get_parser
    parser=get_parser('swift')
    prior=records(BASE)
    assert not prior.keys()-files.keys()
    def errors(s):
        q=[parser.parse(s.encode()).root_node]
        nodes=Counter()
        while q:
            node=q.pop()
            if node.is_error or node.is_missing:
                nodes[(node.type,node.is_missing)]+=1
            if node.has_error:
                q.extend(node.children)
        return nodes
    old=new=changed=0
    for name,content in files.items():
        a=errors(prior.get(name,''))
        b=a
        if prior.get(name)!=content:
            changed+=1
            b=errors(content)
        old+=sum(a.values());new+=sum(b.values())
        if a or b:
            print('parser markers',name, sum(a.values()),sum(b.values()))
        assert not b-a,(name,b-a)
    print('Swift files',len(files),'test source files',sum(p.startswith('Tests/') for p in files),
          'changed',changed,'baseline diagnostic nodes',old,'candidate nodes',new)
    print('Marker counts only; unchanged counts can mask different errors. Run Xcode separately.')

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--revision',default='HEAD')
    ap.add_argument('--sites',action='store_true')
    ap.add_argument('--parse',action='store_true')
    args=ap.parse_args()
    if not __debug__:
        raise SystemExit('Run without Python -O: assertions are checks.')
    rev=git('rev-parse','--verify','--end-of-options',args.revision+'^{commit}').decode().strip()
    print('Native source only',rev)
    files=records(rev)
    geometry(files,inventory(files,args.sites))
    contrast(files['App/Sources/Shared/Theme.swift'])
    photos(files)
    durability(files)
    journals(files,rev==BASE)
    if rev != BASE:
        candidate(files)
    if args.parse:
        parse(files)

if __name__=='__main__':
    main()

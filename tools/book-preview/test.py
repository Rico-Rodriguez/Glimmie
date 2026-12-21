"""Exercise the packaged preview and the local iOS pages in Chromium or WebKit."""
import os
import tempfile
from pathlib import Path
from playwright.sync_api import sync_playwright
from pack import build, BOOK

def check(p, expression):
    if not p.evaluate(expression):
        state = p.evaluate("({currentPage,mode,x,y,burst,wildAt,now,dragging:!!drag,style})")
        raise AssertionError((expression,state))

def eventually(p, expression):
    for _ in range(80):
        if p.evaluate(expression):
            return
        p.wait_for_timeout(80)
    check(p,expression)

def drag(p, start, end):
    p.mouse.move(*start)
    p.mouse.down()
    p.mouse.move(*end,steps=9)
    p.mouse.up()

def solve(p, count):
    p.locator(f'[data-n="{count}"]').click()
    # Move a piece onto its actual matching edge and carry the resulting group.
    # Expose the selected piece on top as if the child had moved the pile.
    for i in range(1,count):
        move = p.evaluate("""i=>{
          const {groups,tiles,w,h}=jigsaw.state();
          const a=groups.find(g=>g.ids.includes(i)), b=groups.find(g=>g.ids.includes(0));
          if(a===b)return null;
          groups.splice(groups.indexOf(a),1);groups.push(a);
          const x=tiles[i].x+w/2,y=tiles[i].y+h/2;
          return [a.dx+x,a.dy+y,Math.min(1180,Math.max(20,b.dx+x)),Math.min(780,Math.max(115,b.dy+y))]
        }""",i)
        if move:
            p.mouse.move(*move[:2])
            p.mouse.down()
            p.mouse.move(*move[2:])
            p.mouse.up()
    check(p,'jigsaw.state().done')

def exercise(p, file):
    p.goto(file.as_uri())
    p.locator('[data-goto=dress]').click()
    p.wait_for_timeout(250)
    for i in ['hair2','gown1','crownPick','glassesPick','wandPick']:
        p.locator('#'+i).click()
    p.mouse.move(770,165)
    p.mouse.down()
    p.mouse.move(390,255,steps=10)
    p.mouse.up()
    eventually(p,"burst")
    check(p,"mode==='low' && burst && !style.crown")
    p.mouse.move(390,257)
    p.mouse.down()
    p.mouse.move(849,331,steps=10)
    p.mouse.up()
    # WebKit can deliver the entire drag in a single animation frame.
    eventually(p,"mode==='bean' && wildAt<now")
    p.locator('#back').click()
    p.reload()
    p.locator('[data-goto=dress]').click()
    check(p,"mode==='bean' && style.hair===2 && style.gown===1 && style.glasses===1")
    p.locator('#reset').click()
    check(p,"mode==='home' && style.hair===0")
    p.locator('#reset').click()
    check(p,"mode==='bean' && style.hair===2")
    eventually(p,"wildAt < now")
    drag(p,(355,177),(455,197))
    check(p,"wildAt===Infinity && !book.dress.wild")
    p.mouse.click(850,340)
    eventually(p,"mode==='hide' && peek")
    crown = p.locator('#crownPick').bounding_box()
    drag(p,(crown['x']+crown['width']/2,crown['y']+crown['height']/2),(848,501))
    check(p,"mode==='hide' && !style.crown && hop>0")
    print('Smoothed wild hair and offered Bean the crown')
    p.click('#custom')
    p.click('[aria-label="Dye"]')
    p.click('[aria-label="Mint"]')
    p.click('[aria-label="Flowers"]')
    drag(p,(525,510),(680,510))
    p.click('[aria-label="Wear it"]')
    check(p,'book.dress.designs[1].marks.length>1 && book.dress.designs[1].dye===4')
    p.locator('#back').click()
    p.locator('[data-goto=stickers]').click()
    if os.getenv('BOOK_ENGINE') == 'webkit':
        for start,stop in [((867,125),(621,120)),((610,554),(714,530))]:
            p.mouse.move(*start)
            p.mouse.down()
            p.mouse.move(*stop,steps=6)
            p.mouse.up()
    else:
        session=p.context.new_cdp_session(p)
        def touch(event, *points):
            session.send('Input.dispatchTouchEvent',{'type':'touch'+event,'touchPoints':[dict(id=k+1,x=x,y=y) for k,(x,y) in enumerate(points)]})
        touch('Start',(867,125))
        touch('Start',(867,125),(610,554))
        touch('Move',(811,125),(576,555))
        touch('Move',(685,117),(645,540))
        touch('Move',(621,120),(714,530))
        touch('End')
    check(p,"Math.abs(book.stickers.pos.cloud.x - 621)<6 && book.stickers.pos.bean.x>707")
    p.locator('#back').click()
    p.locator('[data-goto=stickers]').click()
    check(p,"document.getElementById('s-cloud').getAttribute('transform').includes('621')")
    p.mouse.move(620,125)
    p.mouse.down()
    p.mouse.move(650,125)
    check(p,"document.querySelector('#s-cloud .bend path')!==null")
    p.mouse.move(629,125)
    p.mouse.up()
    check(p,"Math.abs(book.stickers.pos.cloud.x-621)<6")
    drag(p,(726,533),(1032,376))
    check(p,"book.stickers.tucked")
    p.reload()
    p.locator('[data-goto=stickers]').click()
    drag(p,(1032,461),(862,390))
    check(p,"book.stickers.pos.bean.x===book.stickers.pos.basket.x && book.stickers.pos.bean.y===book.stickers.pos.basket.y-82")
    drag(p,(865,592),(389,488))
    check(p,"book.stickers.bites===1")
    drag(p,(389,488),(862,390))
    check(p,"book.stickers.bites===0")
    print('Reversed peel, carried Bean and refilled cake')
    p.click('#sheets')
    p.click('#tray [aria-label="unicorn"]')
    p.click('#location')
    check(p,"book.indoor && document.querySelector('#s-cloud').style.display==='none'")
    p.click('#sheets')
    p.click('#tray [aria-label="kitty"]')
    p.click('#location')
    check(p,"book.stickers.extras.includes('unicorn') && book.party.extras.includes('kitty') && !book.stickers.extras.includes('kitty')")
    p.locator('#back').click()
    p.locator('[data-goto=puzzle]').click()
    eventually(p,"jigsaw.state().groups.length>0")
    # Arrange the starting island at the center for a repeatable traversal.
    for count in [6,12,24]:
        p.locator(f'[data-n="{count}"]').click()
        p.evaluate("Object.assign(jigsaw.state().groups.find(g=>g.ids.includes(0)),{dx:230,dy:151})")
        solve(p,count)
        print('Joined',count,'pieces')
    p.reload()
    p.locator('[data-goto=puzzle]').click()
    check(p,'jigsaw.state().count===24 && jigsaw.state().done')
    p.click('#pictures')
    p.click('[data-picture=scene1]')
    check(p,"book.puzzle.picture==='scene1' && !jigsaw.state().done")
    p.click('#pictures')
    p.click('[data-picture=lake]')
    check(p,"jigsaw.state().done")
    p.locator('#reset').click()
    check(p,'jigsaw.state().count===24 && !jigsaw.state().done && book.puzzle.layouts[12].length===1')
    p.locator('#reset').click()
    check(p,'jigsaw.state().count===24 && jigsaw.state().done')
    p.locator('#back').click()
    p.locator('[data-goto=color]').click()
    eventually(p,"document.querySelector('#drawing canvas').getContext('2d').getImageData(0,0,1,1).data[3]>0")
    p.mouse.click(160,50)
    check(p,"localStorage.getItem('glimmie.sample')?.length>100")
    p.locator('[aria-label=Undo]').click()
    p.locator('#back').click()
    p.locator('#sound').click()
    p.reload()
    check(p,'!audible')

def test():
    with tempfile.TemporaryDirectory() as temp, sync_playwright() as pw:
        demo=Path(temp)/'play.html'
        build(demo)
        engine = pw.webkit if os.getenv("BOOK_ENGINE") == "webkit" else pw.chromium
        browser=engine.launch(channel=os.getenv('BOOK_BROWSER') or None,headless=True)
        errors=[]
        p=browser.new_page(viewport={'width':1200,'height':800},has_touch=True)
        p.on('pageerror',lambda e:errors.append(str(e)))
        p.on('console',lambda m:errors.append(m.text[:120]) if m.type=='error' else None)
        p.set_default_timeout(4000)
        exercise(p,demo)
        p.add_init_script("""window.messages=[];window.webkit={messageHandlers:{book:{postMessage:m=>{
          messages.push(m);
          if(m.action==='cover')finishCover(m.page,'');
        }}}};window.bookMuted=true;window.bookCovers={}""")
        p.goto((BOOK/'index.html').as_uri())
        p.locator('[data-goto=stickers]').click()
        p.locator('#back').click()
        p.locator('[data-goto=dress]').click()
        p.locator('#hair1').click()
        p.locator('#sound').click()
        p.locator('#back').click()
        p.locator('[data-goto=color]').click()
        check(p,"['cover','save','mute'].every(a=>messages.some(m=>m.action===a)) && messages.at(-1).action==='coloring'")
        browser.close()
        assert not errors,errors
        print('Book interactions and message contract passed')

if __name__=='__main__':
    test()

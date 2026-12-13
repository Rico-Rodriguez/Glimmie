"""Browser proof and export. From root: uv run --no-project --with playwright python docs/art/ux-character/review.py"""
import argparse
import os
from pathlib import Path
from playwright.sync_api import sync_playwright

SRC = Path(__file__).resolve().parent
CHAPTERS = {"dress": "dressup", "fair": "fairies", "salon": "salon", "spa": "spa"}
DOORS = ("makeup", "nails", "pets", "playhouse", "runway", "gallery")
DECKS = {
    "fair": [[("tea", "teaTable")], [("swing", "swingSeat")], [("brush", "wings")], [("bubble", "visitor")]],
    "salon": [[("comb", "vanity"), ("clip", "vanity")], [("shower", "vanity"), ("comb", "vanity")], [("clip", "vanity")]],
    "spa": [[("duck", "bath")], [("cucumber", "eyes")], [("sponge", "bath"), ("towel", "shoulders")]],
}


def attr(page, key):
    return page.locator("#app").get_attribute(f"data-{key}")


def action(page, event, id=None):
    return page.locator(f'[data-event="{event}"]' + (f'[data-id="{id}"]' if id else ""))


def press(page, event, id=None):
    action(page, event, id).tap()


def assertions(page, url, width, height):
    page.goto(f"{url}?chapter=dress")
    assert action(page, "open").count() == 6
    assert page.get_by_role("button", name="Nail salon").count() == 1
    action(page, "wardrobe", "wardrobe").tap()
    for door in DOORS:
        press(page, "open", door)
        assert action(page, "open").count() == 0
        assert action(page, "tool").count() >= 2
        page.get_by_role("button", name="Back to dressing room", exact=True).focus()
        page.keyboard.press("Enter")
        assert action(page, "open").count() == 6
        assert page.evaluate("document.activeElement.dataset.id") == door
    press(page, "open", "nails")
    press(page, "tool", "polish")
    press(page, "apply", "nail")
    assert attr(page, "phase") == "delight"
    press(page, "next", "next")
    press(page, "open", "runway")
    press(page, "tool", "walk")
    assert attr(page, "step") == "0"
    for i, item in enumerate(("outfit", "walk"), 1):
        press(page, "tool", item)
        press(page, "apply", "stage")
        assert attr(page, "step") == str(i)
    assert attr(page, "phase") == "delight"
    press(page, "retry", "retry")
    assert attr(page, "step") == "0"
    for ch, visitors in DECKS.items():
        page.goto(f"{url}?chapter={ch}")
        for idx, goals in enumerate(visitors):
            assert attr(page, "visitor") == str(idx)
            assert attr(page, "phase") == "need"
            assert action(page, "next").count() == 0
            assert action(page, "apply").count() == 1
            for n, (tool, target) in enumerate(goals):
                press(page, "apply", target)
                assert attr(page, "step") == str(n)
                press(page, "tool", tool)
                press(page, "apply", target)
            assert attr(page, "phase") == "delight"
            assert action(page, "tool").count() == 0
            press(page, "next", "next")
        assert attr(page, "visitor") == "0"
    for ch in CHAPTERS:
        page.goto(f"{url}?chapter={ch}")
        boxes = page.locator("#app [role=button]").evaluate_all(
            "(els)=>els.map(e=>{const r=e.getBoundingClientRect();return [r.x,r.y,r.width,r.height];})"
        )
        for x,y,w,h in boxes:
            assert w>=44 and h>=44 and x>=0 and y>=0 and x+w<=width+1 and y+h<=height+1,(ch,x,y,w,h)
        assert page.locator("#app svg").text_content().strip() == ""
        assert page.locator("#app svg").bounding_box()["height"] == height
    print(f"{width}x{height}: all four chapter flows, tap targets, keyboard return and zero printed words passed")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", type=Path, default=Path("build/ux-character-review"))
    ap.add_argument("--browser", default=os.environ.get("GLIMMIE_CHROMIUM"))
    args = ap.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    template=(SRC/"prototype.html").read_text(encoding="utf-8")
    for name in ("model.js", "prototype.js"):
        script=(SRC/name).read_text(encoding="utf-8")
        template=template.replace(f'<script src="{name}"></script>',"<script>\n"+script+"\n</script>")
    product=(args.out/"glimmie-ux-character-prototype.html").resolve()
    product.write_text(template,encoding="utf-8")
    with sync_playwright() as pw:
        edge=Path("C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe")
        browser=pw.chromium.launch(executable_path=args.browser or (str(edge) if edge.is_file() else None))
        for width,height in ((1024,768),(1366,768),(844,390)):
            page=browser.new_page(viewport={"width":width,"height":height},has_touch=True,reduced_motion="reduce")
            errors=[]
            page.on("pageerror",lambda err:errors.append(str(err)))
            assertions(page,product.as_uri(),width,height)
            assert not errors,errors
            page.close()
        page=browser.new_page(viewport={"width":1250,"height":1020},device_scale_factor=1)
        page.on("pageerror",lambda err: (_ for _ in ()).throw(RuntimeError(str(err))))
        for ch,out in CHAPTERS.items():
            page.goto(f"{product.as_uri()}?sheet&chapter={ch}")
            assert page.locator("figure").count() == 4
            page.locator(".sheet").screenshot(path=args.out/f"glimmie-ux-{out}.jpg",type="jpeg",quality=91)
        page.goto(f"{product.as_uri()}?storyboard")
        assert page.locator("figure").count() == 16
        page.pdf(path=args.out/"glimmie-ux-character-storyboard.pdf",print_background=True,prefer_css_page_size=True)
        print("Exported 4 review sheets and a 16-frame storyboard")
        browser.close()

if __name__ == "__main__":
    main()

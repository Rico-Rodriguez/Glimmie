"use strict";
let skirtKick = 0,
  style,
  poseAt = -10;
function installMirror() {
  const mirror =
    '<g id="mirror" transform="translate(764 174)" tabindex="0" role="button" aria-label="Pose in the mirror" style="cursor:pointer">' +
    '<defs><clipPath id="silver"><ellipse rx="96" ry="130"/></clipPath></defs>' +
    e(0, 6, 110, 144, "#a36637") +
    e(0, 0, 110, 144, "#ffcf66") +
    e(0, 0, 96, 130, "#c7e8e9") +
    '<g clip-path="url(#silver)" pointer-events="none">' +
    '<g transform="translate(124 -126) scale(-.317 .317)"><use href="#girl"/><use id="mirrorHat" href="#hat"/></g>' +
    path(
      "M-116 80L43-153M-88 109L72-132",
      "none",
      'stroke="#fff" stroke-opacity=".29" stroke-width="13"',
    ) +
    "</g>" +
    use("sparkle", -83, -94, 0, 1.28) +
    "</g>";
  scene.insertAdjacentHTML("afterbegin", mirror);
  function pose() {
    poseAt = now;
    smileUntil = now + 1.1;
    cloth();
    skirtKick = 19;
    sparkle(762, 172, 12);
    tone(559, 776, 0.26, 0.05);
    tone(770, 1110, 0.26, 0.04, 0.13);
  }
  el("mirror").addEventListener("click", pose);
  el("mirror").addEventListener("keydown", (ev) => {
    if (["Enter", " "].includes(ev.key)) pose();
  });
}
const outfits = [
  ["Lilac stars", "#e2bdff", "#b080e2", "#7c50a5"],
  ["Strawberry petals", "#ffccbd", "#fa7390", "#b5485a"],
  ["Midnight ball", "#70c7ec", "#5055b4", "#49305d"],
];
const extras = {
  crown:
    path("M-62-38L-34-19L-31-52L-13-32L0-63L20-29L41-48L38-22L61-38L48 0H-48Z", "#ffcf37") +
    path("M-49-12H49L48 1H-48Z", "#f7a529") +
    path("M0-39L11-25L0-13L-11-25Z", "#ff5080") +
    [-62, 0, 61].map((a) => e(a, a ? -38 : -63, 6, 6, "#fff5a2")).join(""),
  glasses:
    both(
      () =>
        e(47, 0, 47, 41, "#80d9f354", 'stroke="#993867" stroke-width="9"') +
        path("M26-25L54-35M38-19L70-30", "none", 'stroke="#fffcee" stroke-width="6"'),
    ) + path("M-7 0H7", "none", 'stroke="#ad406c" stroke-width="8"'),
  ribbon:
    path("M-17 6L-43 66L-20 54L-8 70L3 13L24 68L32 51L51 57L17 6Z", "#ba2e67") +
    both(
      () =>
        path("M0-3Q61-65 62-25Q72 55 0 13Z", "#ff5c87") +
        path("M12 0L38-11", "none", 'stroke="#d83762"'),
    ) +
    e(0, 1, 14, 16, "#ff95ab"),
  wand:
    path("M0 119V0", "none", 'stroke="#552655" stroke-width="15"') +
    path("M0 119V0", "none", 'stroke="#ffbe59" stroke-width="8"') +
    path("M0-57L16-21L57-16L26 10L32 52L0 30L-34 52L-26 9L-54-16L-15-21Z", "#ffdc46") +
    use("heart", 0, 0, 0, 0.45),
};
const wrap = (art, view) =>
  '<svg viewBox="' +
  view +
  '" stroke="#30172b" stroke-width="4" stroke-linejoin="round">' +
  art +
  "</svg>";
function option(id, label, content, action) {
  const b = document.createElement("button");
  b.id = id;
  b.setAttribute("aria-label", label);
  b.innerHTML = content;
  b.onclick = () => {
    if (drag) return;
    action();
    cloth();
    paintLook();
    saveDress();
  };
  return b;
}
function hairStyle(i) {
  if (i === 0) return "";
  if (i === 1)
    return both(
      () =>
        e(95, -91, 55, 59, hair) +
        path("M68-112Q101-159 135-114Q94-136 68-112Z", "#65517c", none) +
        use("daisy", 126, -62, 13, 0.73),
    );
  return both(
    () =>
      path("M58-94C197-138 132 55 198 103Q175 153 131 150Q53 145 84 34Z", hair) +
      path("M118-78Q142 74 166 96Q150 106 137 90Q110 31 118-78Z", "#625080", none) +
      use("daisy", 127, -47, 12, 0.74, "#ff9ba8"),
  );
}
function buildCloset() {
  const panel = el("outfits");
  for (const id of ["hairstyles", "gowns", "jewels"])
    panel.insertAdjacentHTML("beforeend", '<div class="strip" id="' + id + '"></div>');
  for (let i = 0; i < 3; i++) {
    const color = outfits[i][2];
    const mini =
      path(
        "M-25-69Q0-40 25-69L54-45L32-22L23-31L22-2Q58 26 69 54Q0 96-69 54Q-52 20-22-2L-23-31L-32-22L-54-45Z",
        color,
      ) +
      path("M-21-4H21", "none", 'stroke-width="8" stroke="' + outfits[i][3] + '"') +
      use(i === 1 ? "daisy" : "sparkle", 0, 30, 0, i === 1 ? 0.55 : 1.5);
    el("gowns").append(
      option("gown" + i, outfits[i][0], wrap(mini, "-79 -78 158 159"), () => {
        style.gown = i;
        skirtKick = 13;
        smileUntil = now + 0.7;
        sparkle(400, 523, 10);
      }),
    );
    const miniHead =
      hairStyle(i) +
      backHair +
      e(0, 0, 102, 93, skin) +
      fringe +
      both(() => e(38, 12, 9, 14, ink, none)) +
      path("M-12 49Q0 63 12 49", "none", 'stroke-width="7"');
    el("hairstyles").append(
      option(
        "hair" + i,
        ["Bob", "Flower buns", "Long bunches"][i],
        wrap(miniHead, "-195 -180 390 355"),
        () => {
          style.hair = i;
          wildAt = Infinity;
          primp = now + 0.38;
          shock = 0.58;
        },
      ),
    );
  }
  for (const [id, art] of Object.entries(extras)) {
    const view = {
      wand: "-100 -67 200 200",
      crown: "-83 -110 166 166",
      ribbon: "-80 -65 160 160",
      glasses: "-109 -110 218 220",
    }[id];
    el("jewels").append(
      option(id + "Pick", id + " · Pip, Bean, off", wrap(art, view), () => {
        const who = (style[id] = ((style[id] || 0) + 1) % 3);
        if (
          id === "crown" &&
          ((who === 1 && ["pip", "low"].includes(mode)) ||
            (who === 2 && ["bean", "hide"].includes(mode)))
        )
          settle("home");
        if (who === 2) {
          hop = 0.9;
          mew();
        } else if (who === 1) smileUntil = now + 0.48;
        if (id === "wand") magic(who);
      }),
    );
  }
  for (const target of ["head", "catHead", "body", "kitty"]) {
    dom[target].insertAdjacentHTML("beforeend", '<g id="extra-' + target + '"></g>');
  }
}
function magic(who) {
  if (!who) return;
  const [a, b] = who === 1 ? [559, 351] : [950, 449];
  sparkle(a, b, 17, true);
  sparkle(who === 1 ? 850 : 392, who === 1 ? 456 : 302, 14);
  tone(544, 1100, 0.27, 0.05);
  tone(796, 1596, 0.32, 0.035, 0.1);
  smileUntil = now + 1;
  hop = 1;
}
function selectCostume(ev) {
  const item = ev.target.closest("[data-worn]")?.dataset.worn;
  if (!item) return false;
  if (item === "wand") magic(style.wand);
  else el(item + "Pick").click();
  return true;
}
function removeCrown(owner) {
  if (style.crown === (owner === "pip" ? 1 : 2)) {
    style.crown = 0;
    paintLook();
  }
}
function paintLook() {
  const [name, originalTop, originalBottom, band] = outfits[style.gown];
  const design = style.designs?.[style.gown];
  const [top, bottom] = dyes[design?.dye] || [originalTop, originalBottom];
  const stops = el("gown").children;
  stops[0].setAttribute("stop-color", top);
  stops[1].setAttribute("stop-color", bottom);
  dom.locks.innerHTML = hairStyle(style.hair);
  dom.fabric.innerHTML =
    path("M-51 148Q0 159 51 148V164Q0 174-51 164Z", band, 'stroke-width="3"') +
    use("daisy", 0, 158, 5, 0.56);
  if (style.gown === 1)
    dom.fabric.innerHTML += both(
      () => path("M0 173Q12 239 135 233Q116 185 51 161Z", "#ffbdbb") + use("daisy", 61, 211, 10, 0.62),
    );
  if (style.gown === 2)
    dom.fabric.innerHTML +=
      path(
        "M-57 167Q-125 204-168 269Q-101 320 3 294Q112 320 169 269Q137 205 52 167Q0 192-57 167Z",
        dress,
      ) +
      both(
        () =>
          path("M16 177Q70 187 155 265Q78 238 16 177Z", "#a8e8ff") + use("sparkle", 80, 266, 12, 1.25),
      ) +
      use("daisy", 0, 233, 0, 0.91, "#ffd25c");
  dom.fabric.innerHTML += marks(design);
  const pin = (id, n, tf) =>
    style[id] === n ? '<g data-worn="' + id + '" transform="' + tf + '">' + extras[id] + "</g>" : "";
  el("extra-head").innerHTML =
    pin("glasses", 1, "translate(0 5)") +
    pin("ribbon", 1, "translate(86 -66) rotate(18) scale(.85)") +
    pin("crown", 1, "translate(0 -108) rotate(-6) scale(1.25)");
  el("extra-catHead").innerHTML =
    pin("glasses", 2, "translate(0 -13) scale(.85)") +
    pin("ribbon", 2, "translate(60 -61) rotate(22) scale(.62)") +
    pin("crown", 2, "translate(0 -86) rotate(8) scale(.8)");
  el("extra-body").innerHTML = pin("wand", 1, "translate(163 58) rotate(11) scale(1.04)");
  el("extra-kitty").innerHTML = pin("wand", 2, "translate(110 -39) rotate(22) scale(.99)");
  for (let i = 0; i < 3; i++) {
    el("gown" + i).setAttribute("aria-pressed", style.gown === i);
    el("hair" + i).setAttribute("aria-pressed", style.hair === i);
  }
  for (const id of Object.keys(extras)) el(id + "Pick").setAttribute("aria-pressed", !!style[id]);
}
function saveDress() {
  book.dress = { ...style, mode, angle, wild: wildAt <= now };
  changed();
}
function enterDress() {
  reset();
  poseAt = -10;
  const old = book.dress || {};
  style = { designs: structuredClone(old.designs || {}) };
  el("sewing").hidden = true;
  for (const key of ["hair", "gown", ...Object.keys(extras)])
    style[key] = [1, 2].includes(old[key]) ? old[key] : 0;
  if (Object.keys(presets).includes(old.mode)) {
    mode = old.mode;
    angle = clamp(Number(old.angle) || 0, -12, 12);
    [x, y, r] = presets[mode];
    r += angle;
    if (mode === "hide") peekAt = now;
    if (mode === "low") lowAt = now;
    if (old.wild) wildAt = 0;
  }
  paintLook();
}
buildCloset();
installMirror();

const dyes = [
  ["#ffcde9", "#f44989"],
  ["#b4f8ff", "#387ae1"],
  ["#d9c0ff", "#9753e1"],
  ["#fff6a8", "#ffa338"],
  ["#a5ffe0", "#17ab9e"],
  ["#7171bf", "#272650"],
  ["#ffffff", "#f2dded"],
];
function marks(design) {
  return (design?.marks || [])
    .map(([x, y, k, c]) => {
      const tint = dyes[c]?.[0] || cream;
      if (k === 0) return e(x, y, 5, 5, tint, none);
      if (k === 1) return use("daisy", x, y, 0, 0.55, tint);
      if (k === 2) return use("heart", x, y, 0, 0.38);
      return (
        '<g stroke="#744449" stroke-width="2" fill="' +
        tint +
        '">' +
        use("star", x, y, 0, 0.53, tint) +
        "</g>"
      );
    })
    .join("");
}
function sewingRoom() {
  const pane = el("outfits");
  pane.insertAdjacentHTML(
    "beforeend",
    '<button id="custom" aria-label="Design this dress">' +
      wrap(use("daisy", 0, 0, 0, 1.3, "#ffd3e5"), "-50 -50 100 100") +
      '</button><div id="sewing" hidden><svg viewBox="0 0 400 305" stroke="#30172b" stroke-width="3" stroke-linejoin="round"><g transform="translate(200 -42) scale(1.1)" id="model"></g></svg><div id="swatches"></div><div id="stitches"></div></div>',
  );
  const modal = el("sewing"),
    model = el("model");
  let tool = 1,
    color = 6,
    active,
    design;
  function refresh() {
    paintLook();
    const hanger = path(
      "M0 76V62C0 55 16 59 16 44C16 26 -14 24 -14 43M0 76L-63 107H63Z",
      "none",
      'stroke="#ab6e44" stroke-width="6"',
    );
    model.innerHTML = (
      "<g>" +
      hanger +
      skirt +
      bodice.slice(bodice.indexOf("/>") + 2) +
      dom.fabric.innerHTML +
      "</g>"
    ).replace(/ id="[^"]*"/g, "");
    for (const [i, b] of [...el("swatches").children].entries())
      b.setAttribute("aria-pressed", i === color);
    for (const [i, b] of [...el("stitches").children].entries())
      b.setAttribute("aria-pressed", i === tool);
  }
  function button(group, label, html, click) {
    const b = document.createElement("button");
    b.innerHTML = html;
    b.setAttribute("aria-label", label);
    b.onclick = () => {
      if (active) return;
      click();
      refresh();
      cloth();
      saveDress();
    };
    el(group).append(b);
    return b;
  }
  dyes.forEach(
    ([a, b], i) =>
      (button("swatches", ["Rose", "Ocean", "Violet", "Honey", "Mint", "Night", "Pearl"][i], "", () => {
        color = i;
        if (tool === 4) design.dye = i;
      }).style.background = "linear-gradient(" + a + "," + b + ")"),
  );
  ["Pearls", "Flowers", "Hearts", "Stars", "Dye"].forEach((name, i) => {
    const icon =
      i === 4 ? path("M0 -38Q-60 30 0 38Q60 30 0 -38Z", "#57baf9") : marks({ marks: [[0, 0, i, 3]] });
    const size = [10, 21, 21, 22, 48][i];
    button("stitches", name, wrap(icon, [-size, -size, size * 2, size * 2].join(" ")), () => {
      tool = i;
      if (i === 4) design.dye = color;
    });
  });
  button("stitches", "Undo detail", "↶", () => {
    if (!design.marks.pop()) delete design.dye;
  });
  button("stitches", "Wear it", "✓", () => {
    modal.hidden = true;
    poseAt = now;
    smileUntil = now + 1;
    skirtKick = 18;
    hop = 1;
    sparkle(397, 522, 16, true);
    tone(462, 924, 0.36);
  });
  el("custom").onclick = () => {
    if (drag) return;
    design = style.designs[style.gown] ??= { marks: [] };
    modal.hidden = false;
    refresh();
    cloth();
  };
  const clothView = model.parentNode;
  function stitch(ev) {
    if (active?.id !== ev.pointerId) return;
    const p = stage.createSVGPoint();
    p.x = ev.clientX;
    p.y = ev.clientY;
    const local = p.matrixTransform(model.getScreenCTM().inverse());
    const x = Math.round(local.x),
      y = Math.round(local.y);
    if (
      y < 110 ||
      y > 264 ||
      Math.abs(x) > Math.min(116, 39 + Math.max(0, y - 153) * 0.84) ||
      y > 264 - Math.abs(x) * 0.26
    )
      return;
    if (Math.hypot(active.x - x, active.y - y) < (tool === 0 ? 11 : 32)) return;
    active.x = x;
    active.y = y;
    design.marks.push([x, y, tool, color]);
    if (design.marks.length > 140) design.marks.shift();
    refresh();
    tone(490 + y, 770 + x, 0.08, 0.024);
  }
  clothView.onpointerdown = (ev) => {
    if (tool === 4 || active) return;
    active = { id: ev.pointerId, x: -999, y: 0 };
    clothView.setPointerCapture(ev.pointerId);
    stitch(ev);
  };
  clothView.onpointermove = stitch;
  clothView.onpointerup =
    clothView.onpointercancel =
    clothView.onlostpointercapture =
      (ev) => {
        if (ev.pointerId === active?.id) {
          active = null;
          saveDress();
        }
      };
}
sewingRoom();

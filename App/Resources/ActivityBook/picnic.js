"use strict";
const picnic = (() => {
  const svg = el("picnic"),
    active = new Map();
  let items,
    frame = 0,
    previous = 0,
    order = [];
  const template = {
    pip: [389, 515, 125, 186],
    bean: [622, 563, 107, 92],
    cake: [865, 591, 86, 71],
    basket: [1032, 458, 112, 94],
    umbrella: [417, 222, 221, 104],
    cloud: [867, 127, 127, 75],
  };
  const toys = {
    unicorn: "toy-unicorn.png",
    bunny: "toy-bunny.png",
    kitty: "toy-kitty.png",
    butterfly: "toy-butterfly.png",
    crown: "toy-crown.png",
    bow: "toy-bow.png",
    balloon: "toy-balloon.png",
    flower: "toy-flower.png",
    strawberry: "toy-strawberry.png",
    cupcake: "toy-cupcake.png",
    sun: "toy-sun.png",
    rainbow: "toy-rainbow.png",
    diamond: "toy-diamond.png",
    fairyGem: "toy-fairyGem.png",
    heart: "toy-heart.png",
    hanbokRibbon: "toy-hanbokRibbon.png",
    sparkle: "toy-sparkle.png",
  };
  const originals = Object.keys(template);
  const pack = document.createElement("div");
  pack.id = "pack";
  pack.className = "page";
  pack.innerHTML =
    '<button id="sheets" aria-label="Sticker sheets"><img src="' +
    toys.unicorn +
    '"><b>+</b></button><div id="tray" hidden></div>';
  document.querySelector("main").insertBefore(pack, el("home"));
  const tray = el("tray");
  pack.insertAdjacentHTML(
    "beforeend",
    '<button id="location" aria-label="Change sticker scene"></button>',
  );
  el("location").onclick = () => {
    if (active.size) return;
    cancelAnimationFrame(frame);
    save();
    book.indoor = !book.indoor;
    changed();
    enter();
    cloth();
  };
  let packIndex = 0,
    links = {};
  const pages = [
    ["unicorn", "bunny", "kitty", "butterfly", "flower", "sun"],
    ["crown", "bow", "balloon", "strawberry", "cupcake", "rainbow"],
    ["fairyGem", "diamond", "heart", "hanbokRibbon", "sparkle"],
  ];
  for (const k in toys) {
    const w = ["unicorn", "kitty", "bunny"].includes(k) ? 110 : k === "rainbow" ? 147 : 68;
    template[k] = [600, 380, w, w];
  }
  function decorate() {
    tray.replaceChildren();
    function button(label, html, click) {
      const b = document.createElement("button");
      b.setAttribute("aria-label", label);
      b.innerHTML = html;
      b.onclick = click;
      tray.append(b);
      return b;
    }
    function turn(n) {
      packIndex = (packIndex + n + pages.length) % pages.length;
      cloth();
      decorate();
    }
    button("Previous sheet", "‹", () => turn(-1));
    for (const k of pages[packIndex]) {
      const a = items[k];
      const b = button(k, '<img draggable="false" src="' + toys[k] + '">', () => {
        if (active.size) return;
        a.visible = !a.visible;
        a.node.style.display = a.visible ? "" : "none";
        delete links[k];
        for (const prop in links) if (links[prop] === k) delete links[prop];
        if (a.visible) {
          const spots = [
            [595, 330],
            [157, 440],
            [1020, 230],
            [736, 240],
            [239, 300],
            [686, 560],
            [926, 520],
            [227, 573],
          ];
          const score = ([x, y]) =>
            Math.min(
              ...Object.values(items)
                .filter((b) => b !== a && b.visible)
                .map((b) => Math.hypot(b.x - x, b.y - y) - b.w),
            );
          move(a, ...spots.sort((u, v) => score(v) - score(u))[0]);
          a.flash = 1;
          pose(a);
          front(a);
          crack(0.34);
          tone(350, 760, 0.14);
        } else cloth();
        save();
        decorate();
      });
      b.setAttribute("aria-pressed", a.visible);
    }
    button("Next sheet", "›", () => turn(1));
  }
  function front(a) {
    order = order.filter((k) => k !== a.k).concat(a.k);
    el("sheet").append(a.node);
  }
  el("sheets").onclick = () => {
    tray.hidden = !tray.hidden;
    decorate();
    cloth();
  };
  const pets = ["pip", "bean", "bunny", "kitty", "unicorn"];
  const offsets = {
    crown: -1,
    bow: -0.67,
    balloon: -1.3,
    hanbokRibbon: 0.26,
    heart: 0.12,
    diamond: 0.16,
  };
  function follow() {
    for (const [prop, id] of Object.entries(links)) {
      const a = items[prop],
        b = items[id];
      if (!a || !b || held(a)) continue;
      const bx = b.x + (prop === "balloon" ? 108 : 0),
        by = b.y + offsets[prop] * b.h;
      if (a.tx !== bx || a.ty !== by) {
        move(a, bx, by);
        a.tx = bx;
        a.ty = by;
        pose(a);
      }
    }
  }
  function interact(a) {
    const near = (b, r) => b.visible && Math.hypot(b.x - a.x, b.y - a.y) < r;
    if ((a.k === "sun" && near(items.cloud, 184)) || (a.k === "cloud" && near(items.sun, 184))) {
      const rainbow = items.rainbow;
      rainbow.visible = true;
      rainbow.node.style.display = "";
      move(rainbow, items.cloud.x, items.cloud.y + 113);
      pose(rainbow);
      front(rainbow);
      [440, 554, 659, 880].forEach((n, i) => tone(n, n, 0.34, 0.04, i * 0.085));
    }
    if (a.k === "butterfly" && near(items.flower, 150)) {
      items.flower.shake = 0.87;
      move(a, items.flower.x + 54, items.flower.y - 75);
      tone(565, 1210, 0.32);
    }
    const target = pets
      .map((k) => items[k])
      .filter((b) => b.visible && b !== a)
      .map((b) => ({ b, d: Math.hypot(b.x - a.x, b.y + (offsets[a.k] || 0) * b.h - a.y) }))
      .sort((u, v) => u.d - v.d)[0];
    if (!target || target.d > 130) return;
    const b = target.b;
    if (a.k in offsets) {
      links[a.k] = b.k;
      a.tx = null;
      follow();
      tone(480, 820, 0.15);
    } else if (["cupcake", "strawberry"].includes(a.k)) {
      a.visible = false;
      a.node.style.display = "none";
      b.shake = 0.86;
      tone(360, 106, 0.15);
      tone(630, 190, 0.19, 0.06, 0.15);
    } else if (a.k === "fairyGem" && ["bunny", "kitty", "unicorn"].includes(b.k)) {
      const next = items[{ bunny: "kitty", kitty: "unicorn", unicorn: "bunny" }[b.k]];
      const old = [next.x, next.y, next.visible];
      move(next, b.x, b.y);
      next.visible = true;
      next.node.style.display = "";
      next.shake = 0.9;
      pose(next);
      front(next);
      move(b, old[0], old[1]);
      b.visible = old[2];
      b.node.style.display = b.visible ? "" : "none";
      pose(b);
      for (const prop in links) if (links[prop] === b.k) links[prop] = next.k;
      move(a, a.x + 124, a.y - 66);
      front(a);
      tone(300, 1360, 0.44);
    }
  }
  const umbrella =
    path("M0 -96V109C0 164 68 153 56 105", "none", 'stroke-width="18"') +
    path("M0 -96V109C0 164 68 153 56 105", "none", 'stroke="#ffbd4e" stroke-width="9"') +
    path(
      "M-212 53Q-185-82 0-85Q185-82 212 53Q172 9 118 61Q67 8 0 64Q-67 8-118 61Q-172 9-212 53Z",
      "#ff6496",
    ) +
    path(
      "M-118 59Q-110-49 0-84Q-39-11 0 62Q-67 10-118 59M118 59Q110-49 0-84Q163-68 212 53Q172 10 118 59",
      "#ff98af",
    ) +
    path("M-184 14Q-153-37-95-49M-84 2Q-74-24-49-44", "none", 'stroke="#ffecd0" stroke-width="9"') +
    use("daisy", 50, -10, 0, 0.76);
  const cloud =
    path(
      "M-76 54C-144 55-133-37-78-26C-69-86 15-92 33-43C66-66 102-32 92-3C147 9 121 59 86 54Z",
      "#f8fbff",
    ) +
    path(
      "M-117 17Q-88 49-48 22Q-14 48 33 21Q65 39 115 17Q122 49 83 51H-76Q-114 50-117 17Z",
      "#bac9ec",
      none,
    ) +
    both(() => e(29, 0, 6, 9, ink, none) + e(52, 9, 12, 7, "#f0a2ac", none)) +
    path("M-12 8Q0 23 12 8", "none");
  const cake =
    e(0, 49, 87, 19, "#c6e3f9") +
    path("M-70 38V-28H70V38Q0 69-70 38", "#ffe2a3") +
    path("M-70 3Q0 34 70 3V22Q0 48-70 22Z", "#f97989") +
    path("M-73-31Q-65-62 12-54Q75-51 73-28L73-4Q56 14 45-4Q32 28 9 0Q-9 28-29 1Q-59 15-73-5Z", cream) +
    [-40, 0, 39]
      .map(
        (x, j) =>
          '<g class="berry">' +
          e(x, j % 2 ? -57 : -44, 17, 21, "#f54a5a") +
          use("leaf", x - 4, j % 2 ? -73 : -59, 5, 0.43) +
          e(x - 4, j % 2 ? -60 : -43, 4, 5, "#ffe7ac", none) +
          "</g>",
      )
      .join("");
  const basket =
    path("M-77 7C-83-109 77-109 77 7", "none", 'stroke-width="20"') +
    path("M-77 7C-83-109 77-109 77 7", "none", 'stroke="#c78446" stroke-width="11"') +
    path("M-103-7L-76 72Q0 98 76 72L103-7Z", "#e3a052") +
    path(
      "M-93 26H93M-81 56H81M-64-3L-49 78M-19 0V84M20 0V84M64-4L49 78",
      "none",
      'stroke="#b77842" stroke-width="7"',
    ) +
    e(0, -8, 103, 24, "#925236") +
    path("M-96-2Q0 26 96-3L74 43L45 13L14 39L-28 15L-74 43Z", "#fc8286") +
    use("daisy", 0, 29, 0, 0.74);
  function copyRig(id) {
    const node = dom[id].cloneNode(true);
    // Neutral eyes stay inside their sockets. References to the hidden
    // rig's clip paths can otherwise erase both pupils in a second SVG.
    node.querySelectorAll("[clip-path]").forEach((n) => n.removeAttribute("clip-path"));
    node.removeAttribute("transform");
    node.querySelectorAll('[id^="catEar"]').forEach((n) => n.classList.add("felt-ear"));
    node.querySelectorAll("[id]").forEach((n) => n.removeAttribute("id"));
    node.removeAttribute("id");
    return node.outerHTML;
  }
  function figures() {
    // Keep Pip's last dress and hair, leaving loose accessories in the fitting room.
    const before = style;
    const selected = (key) => ([1, 2].includes(book.dress?.[key]) ? book.dress[key] : 0);
    style = { hair: selected("hair"), gown: selected("gown"), designs: book.dress?.designs };
    paintLook();
    for (let j = 0; j < 2; j++) {
      at("arm" + j, 62, 109, j ? -66 : -39);
      at("eye" + j, 48, 1, 9);
      at("pupil" + j, -6, 4);
      at("brow" + j, 46, -47);
      at("catEye" + j, 39, -13, -3);
      at("catPupil" + j, -6, 2);
      at("catEar" + j, 55, -64, 0);
      show("lid" + j, false);
      for (const k of ["bunch", "love", "closed", "catClosed"]) show(k + j, false);
      for (const k of ["eye", "catEye"]) show(k + j, true);
    }
    at("body", 0, 0);
    at("head", 0, 0);
    at("backHair", 0, 0);
    at("fringe", 0, 0);
    at("skirt", 0, 0);
    at("wing0", 0, 0);
    at("wing1", 0, 0);
    at("catHead", 0, -41);
    at("tail", 12, 25, -12);
    for (const k of ["wild", "extraHair", "kittygasp", "oh", "proud", "grin"]) show(k, false);
    show("smile", true);
    show("kittymouth", true);
    const pip = '<g transform="translate(0 -82) scale(.68)">' + copyRig("girl") + "</g>";
    const bean = '<g transform="translate(-14 19) scale(.75)">' + copyRig("kitty") + "</g>";
    style = before;
    return { pip, bean, cloud, umbrella, basket, cake };
  }
  function build() {
    const art = figures();
    for (const [name, url] of Object.entries(toys)) {
      const w = template[name][2];
      art[name] =
        '<image x="' +
        -w +
        '" y="' +
        -w +
        '" width="' +
        2 * w +
        '" height="' +
        2 * w +
        '" href="' +
        url +
        '"/>';
    }
    svg.innerHTML =
      '<defs><filter id="vinyl" x="-50%" y="-50%" width="200%" height="200%" color-interpolation-filters="sRGB">' +
      '<feMorphology in="SourceAlpha" operator="dilate" radius="8" result="edge"/><feFlood flood-color="#fffcf4"/><feComposite in2="edge" operator="in" result="white"/><feOffset in="edge" dy="4" result="seam"/><feFlood flood-color="#ad8990"/><feComposite in2="seam" operator="in" result="rim"/><feMerge><feMergeNode in="rim"/><feMergeNode in="white"/><feMergeNode in="SourceGraphic"/></feMerge></filter>' +
      '<linearGradient id="fold" x2="1" y2=".2"><stop stop-color="#f5d8c4"/><stop offset=".6" stop-color="#fffbee"/><stop offset="1" stop-color="#beb4c3"/></linearGradient>' +
      '<linearGradient id="shine" x2=".2" y2="1"><stop stop-color="white" stop-opacity=".6"/><stop offset=".5" stop-color="white" stop-opacity="0"/></linearGradient></defs>' +
      '<g id="rain" pointer-events="none"></g><g id="sheet" stroke="#311932" stroke-width="4.6"></g><g id="splash" pointer-events="none"></g>';
    for (const k of Object.keys(template)) {
      const [, , w, h] = template[k];
      el("sheet").insertAdjacentHTML(
        "beforeend",
        '<g class="puffy" id="s-' +
          k +
          '" role="img" aria-label="' +
          k +
          '" data-item="' +
          k +
          '">' +
          '<g class="cut" filter="url(#vinyl)">' +
          art[k] +
          "</g>" +
          '<g class="shine" pointer-events="none" stroke="none">' +
          e(0, -h * 0.35, w * 0.58, h * 0.37, "url(#shine)") +
          "</g>" +
          '<g class="bend" pointer-events="none" stroke="none"></g></g>',
      );
      el("s-" + k).children[1].style.pointerEvents = "none";
    }
    el("rain").innerHTML = Array.from(
      { length: 63 },
      () => '<path stroke="#559eca" stroke-width="5" d="M0 0l-3 12"/>',
    ).join("");
  }
  function enter() {
    build();
    tray.hidden = true;
    const indoor = book.indoor === true;
    const saved = indoor ? book.party : book.stickers;
    svg.style.backgroundImage = indoor ? 'url("room.png")' : 'url("hill.png")';
    el("location").style.backgroundImage = indoor ? 'url("hill.png")' : 'url("room.png")';
    const party = {
      pip: [365, 478],
      bean: [855, 491],
      basket: [1037, 649],
      cake: [610, 601],
      balloon: [541, 177],
      bunny: [172, 525],
      crown: [834, 329],
      heart: [655, 356],
    };
    if (indoor && !saved) links.crown = "bean";
    const names = Object.keys(template);
    order = [
      ...new Set([
        ...(Array.isArray(saved?.order) ? saved.order.filter((k) => names.includes(k)) : []),
        ...names,
      ]),
    ];
    links = { ...saved?.links };
    items = {};
    for (const k of order) {
      const [x, y, w, h] = template[k],
        s = saved?.pos?.[k];
      const a = (items[k] = {
        k,
        w,
        h,
        x,
        y,
        theta: 0,
        wet: false,
        shake: 0,
        node: el("s-" + k),
        z: 0,
        roll: 0,
        flash: 0,
      });
      if (Number.isFinite(s?.x) && Number.isFinite(s?.y)) move(a, s.x, s.y);
      else if (indoor && party[k]) move(a, ...party[k]);
      if (k === "bean" && typeof saved?.tucked === "boolean") a.tucked = saved.tucked;
      a.visible = originals.includes(k) || saved?.extras?.includes(k) === true;
      if (indoor) {
        if (k === "cloud" || k === "umbrella") a.visible = false;
        if (!saved && party[k]) a.visible = true;
      }
      if (!a.visible) a.node.style.display = "none";
      el("sheet").append(a.node);
      pose(a);
    }
    const eaten = clamp(Number(saved?.bites) || 0, 0, 3);
    svg.querySelectorAll(".berry").forEach((q, i) => {
      if (i < eaten) q.style.display = "none";
    });
    previous = performance.now();
    frame = requestAnimationFrame(tick);
  }
  function save() {
    const pos = {};
    for (const [k, a] of Object.entries(items)) {
      const held = [...active.values()].find((d) => d.a === a);
      pos[k] = { x: held ? held.x : a.x, y: held ? held.y : a.y };
    }
    const bites = Array.from(svg.querySelectorAll(".berry")).filter(
      (q) => q.style.display === "none",
    ).length;
    const tuck = [...active.values()].find((d) => d.a === items.bean)?.tucked ?? items.bean.tucked;
    if (tuck) pos.bean = { x: pos.basket.x, y: pos.basket.y - 82 };
    book[book.indoor ? "party" : "stickers"] = {
      pos,
      order: [...order],
      bites,
      tucked: !!tuck,
      links: { ...links },
      extras: order.filter((k) => toys[k] && items[k].visible),
    };
    changed();
  }
  function move(a, x, y) {
    a.x = clamp(x, a.w * 0.53 + 20, 1180 - a.w * 0.53);
    a.y = clamp(y, a.h * 0.62 + 22, 770 - a.h * 0.62);
  }
  function pose(a) {
    const jitter = Math.sin(a.shake * 47) * a.shake;
    a.node.setAttribute(
      "transform",
      "translate(" +
        (a.x + jitter * 16) +
        " " +
        (a.y - a.z * 12) +
        ") rotate(" +
        (a.roll + jitter * 12) +
        ") scale(" +
        (1 + a.z * 0.047) +
        " " +
        (1 + a.z * 0.035 - a.flash * 0.09) +
        ")",
    );
    a.node.style.filter = "drop-shadow(0 " + (4 + a.z * 16) + "px " + (2 + a.z * 5) + "px #56334a48)";
    const [cut, shine, bend] = a.node.children,
      f = a.landing ? 0 : a.peel || 0;
    if (f > 0 && f < 1) {
      const t = a.side || 1,
        vertical = a.vertical,
        span = vertical ? a.h : a.w,
        extent = vertical ? a.w : a.h,
        x = (-1 + 0.47 * Math.sin(f * Math.PI)) * span * t,
        ww = span * 1.65;
      const end = t * ww,
        top = extent * 1.65;
      cut.style.clipPath =
        "polygon(" +
        (vertical ? [-top, x, -top, end, top, end, top, x] : [x, -top, end, -top, end, top, x, top])
          .map((n, i) => n + "px" + (i % 2 ? (i === 7 ? "" : ",") : " "))
          .join("") +
        ")";
      const r = Math.sin(f * Math.PI);
      bend.setAttribute("transform", vertical ? "rotate(90)" : "");
      bend.innerHTML = path(
        "M" +
          x +
          " " +
          -extent * r * 0.78 +
          "q" +
          t * 85 * r +
          " " +
          extent * r * 0.8 +
          " 0 " +
          extent * r * 1.58 +
          "Z",
        "url(#fold)",
      );
    } else {
      cut.style.clipPath = "";
      bend.replaceChildren();
      if (a.landing) {
        const q = a.landing;
        bend.setAttribute("transform", a.vertical ? "rotate(90)" : "");
        const x = (a.vertical ? a.h : a.w) * a.side * (1 - 0.52 * q);
        const h = (a.vertical ? a.w : a.h) * q * 0.58;
        bend.innerHTML = path(
          "M" + x + " " + -h + "q" + -a.side * 30 * q + " " + h + " 0 " + 2 * h + "Z",
          "url(#fold)",
        );
      }
    }
    shine.setAttribute("opacity", f > 0 && f < 1 ? 0 : 0.55 + 0.42 * a.z);
    shine.setAttribute("transform", "translate(" + a.roll * 1.2 + " " + a.z * 15 + ")");
  }
  function crack(strength) {
    if (!ac || !audible) return;
    const len = Math.floor(ac.sampleRate * 0.038),
      buf = ac.createBuffer(1, len, ac.sampleRate),
      samples = buf.getChannelData(0);
    for (let i = 0; i < len; i++)
      samples[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / len, 4) * strength;
    const node = ac.createBufferSource(),
      filter = ac.createBiquadFilter();
    filter.type = "bandpass";
    filter.frequency.value = 950 + Math.random() * 1570;
    node.buffer = buf;
    node.connect(filter);
    filter.connect(ac.destination);
    node.start();
  }
  function start(ev) {
    const name = ev.target.closest("[data-item]")?.dataset.item;
    if (!name || active.has(ev.pointerId) || [...active.values()].some((d) => d.a === items[name]))
      return;
    const a = items[name],
      p = point(ev);
    const tucked = a.tucked;
    tray.hidden = true;
    if (name === "bean") a.tucked = false;
    svg.setPointerCapture(ev.pointerId);
    active.set(ev.pointerId, {
      a,
      x: a.x,
      y: a.y,
      start: p,
      last: 0,
      tucked,
      attached: links[name],
      index: order.indexOf(name),
    });
    a.landing = 0;
    delete links[name];
    a.vertical = Math.abs((p.y - a.y) / a.h) > Math.abs((p.x - a.x) / a.w);
    a.side = (a.vertical ? p.y > a.y : p.x > a.x) ? -1 : 1;
    a.z = 0.22;
    a.peel = 0.08;
    order = order.filter((k) => k !== name).concat(name);
    el("sheet").append(a.node);
    for (const prop in links) if (links[prop] === name) front(items[prop]);
    a.node.classList.add("raised");
    crack(0.1);
    pose(a);
  }
  function dragPiece(ev) {
    const d = active.get(ev.pointerId);
    if (!d) return;
    const a = d.a,
      p = point(ev),
      dx = p.x - d.start.x,
      dy = p.y - d.start.y;
    const f = clamp(Math.hypot(dx, dy) / 54, 0, 1);
    if (!d.free && Math.abs(f - d.last) > 0.055) {
      const delta = Math.abs(f - d.last);
      crack(0.12 + Math.min(0.28, delta * 0.86));
      d.last = f;
    }
    if (f === 1 && !d.free) {
      d.free = true;
      crack(0.31);
    }
    a.peel = d.free ? 1 : Math.max(0.035, f);
    a.z = Math.max(0.22, a.peel);
    a.roll = clamp((d.x + dx - a.x) * 0.26, -11, 11);
    const travel = clamp((a.peel - 0.57) / 0.43, 0, 1);
    move(a, d.x + dx * travel, d.y + dy * travel);
    if (a.k === "basket" && items.bean.tucked && !held(items.bean)) {
      const b = items.bean;
      move(b, a.x, a.y - 82);
      pose(b);
    }
    pose(a);
  }
  function end(ev, abort = false) {
    const d = active.get(ev.pointerId);
    if (!d) return;
    active.delete(ev.pointerId);
    const a = d.a;
    if (abort || !d.free) {
      a.x = d.x;
      a.y = d.y;
      a.tucked = d.tucked;
      if (d.attached) {
        links[a.k] = d.attached;
        a.tx = null;
      }
    }
    if (abort) {
      order = order.filter((k) => k !== a.k);
      order.splice(d.index, 0, a.k);
      order.forEach((k) => el("sheet").append(items[k].node));
    }
    if (a.k === "basket" && items.bean.tucked && !held(items.bean)) {
      const b = items.bean;
      move(b, a.x, a.y - 82);
      pose(b);
    }
    if (
      !abort &&
      d.free &&
      a.k === "bean" &&
      Math.hypot(a.x - items.basket.x, a.y - items.basket.y + 48) < 93 &&
      !held(items.basket)
    ) {
      const v = items.basket;
      move(a, v.x, v.y - 82);
      el("sheet").append(v.node);
      order = order.filter((k) => k !== "basket").concat("basket");
      a.tucked = true;
      mew();
    }
    if (!abort && d.free && a.k === "cake") {
      // Offer a bite. Keep the cake where it was put, and refill at the basket.
      const { pip, bean, basket } = items;
      const berries = a.node.querySelectorAll(".berry");
      // Bean may be tucked in the basket. The nearest center wins.
      const distance = (who, offset) => Math.hypot(who.x - a.x, who.y + offset - a.y);
      const pipDistance = distance(pip, -27),
        beanDistance = distance(bean, 22);
      const best = Math.min(pipDistance, beanDistance);
      if (distance(basket, 0) < Math.min(best, 127)) {
        berries.forEach((q) => (q.style.display = ""));
        tone(450, 890, 0.28, 0.045);
      } else if (best < 127) {
        const fruit = Array.from(berries).find((q) => !q.style.display);
        if (fruit) {
          fruit.style.display = "none";
          const eater = beanDistance < pipDistance ? bean : pip;
          eater.shake = 0.67;
          tone(273, 104, 0.21, 0.087);
          tone(323, 156, 0.15, 0.052, 0.14);
        }
      }
    }
    if (!abort && a.peel < 0.42) {
      if (a.k === "bean") mew();
      if (a.k === "cake") tone(510, 763, 0.19);
      if (a.k === "pip" || a.k === "umbrella") a.shake = 0.55;
    }
    if (!abort && d.free) interact(a);
    follow();
    a.peel = 0;
    a.landing = !abort && d.free ? 1 : 0;
    a.z = a.landing;
    a.roll = 0;
    a.flash = abort ? 0 : 0.62;
    a.node.classList.remove("raised");
    pose(a);
    if (!abort) {
      tone(200, 62, 0.15, 0.13);
      tone(590, 277, 0.042, 0.037, 0.092);
      crack(0.14);
      save();
    }
  }
  function cancel() {
    for (const id of active.keys()) end({ pointerId: id }, true);
  }
  function held(a) {
    return Array.from(active.values()).some((d) => d.a === a);
  }
  svg.onpointerdown = start;
  svg.onpointermove = dragPiece;
  svg.onpointerup = (ev) => end(ev);
  svg.onpointercancel = svg.onlostpointercapture = (ev) => end(ev, true);
  function tick(t) {
    const dt = Math.min(0.05, (t - previous) / 1000);
    previous = t;
    const { cloud: c, umbrella: u, bean: b, basket: v, pip: p } = items;
    follow();
    const base =
      !c.visible || (items.sun.visible && Math.hypot(items.sun.x - c.x, items.sun.y - c.y) < 184)
        ? 1000
        : c.y + 62;
    function floor(x) {
      if (base < u.y && Math.abs(x - u.x) < 210) return u.y - 82 + Math.pow((x - u.x) / 210, 2) * 121;
      return 715;
    }
    let i = 0;
    for (const drop of el("rain").children) {
      const x = c.x + ((i * 73) % 223) - 111;
      const y = base + ((t * 0.39 + i * 89) % 680);
      drop.setAttribute("transform", "translate(" + x + " " + y + ")");
      drop.style.opacity = y < floor(x) ? ".84" : "0";
      i++;
    }
    for (const a of Object.values(items)) {
      if (!a.visible) continue;
      const wet = Math.abs(a.x - c.x) < 145 && base < a.y && floor(a.x) > a.y - a.h * 0.4;
      if (["bean", "pip", "cake"].includes(a.k) && a.wet !== wet) {
        if (wet) {
          a.shake = 0.49;
          tone(316, 500, 0.16, 0.026);
        } else if (a.k === "bean" || a.k === "pip") {
          a.shake = 0.97;
          cloth();
          if (a.k === "bean") {
            mew();
            if (Math.hypot(p.x - b.x, p.y - b.y) < 362) {
              b.spray = t;
              p.shake = 0.6;
            }
          }
        }
        if (a.k === "bean")
          a.node.querySelectorAll(".felt-ear").forEach((ear) => {
            ear.setAttribute(
              "transform",
              wet ? "translate(63 -54) rotate(49) scale(1 .8)" : "translate(55 -64)",
            );
          });
        a.wet = wet;
      }
      if (a.shake || a.flash || a.roll || a.landing || (a.k === "bean" && held(a))) {
        if (a.landing) {
          a.landing = Math.max(0, a.landing - dt / 0.14);
          a.z = a.landing;
        }
        a.shake = Math.max(0, a.shake - 1.27 * dt);
        a.flash = Math.max(0, a.flash - dt * 6);
        a.roll = Math.abs(a.roll) > 0.2 ? a.roll * 0.81 : 0;
        if (a.k === "bean" && a.peel === 1 && held(a)) a.roll += Math.sin(t * 0.008) * 0.86;
        pose(a);
      }
    }
    if (b.tucked === undefined) b.tucked = Math.abs(b.x - v.x) < 2 && Math.abs(b.y - v.y + 82) < 3;
    const splashes = [];
    if (t - b.spray < 490)
      for (let j = 0; j < 7; j++) {
        const q = clamp((t - b.spray - 13 * j) / 410, 0, 1);
        splashes.push(
          e(
            b.x + (p.x - b.x) * q,
            b.y + (p.y - b.y) * q - 45 - (74 + j * 12) * Math.sin(q * Math.PI),
            5,
            7,
            "#66cef9",
            'stroke="white" stroke-width="2"',
          ),
        );
      }
    for (const a of [p, b]) {
      if (a.wet || a.shake > 0.12) {
        for (let j = 0; j < 6; j++) {
          const q = a.wet ? (t / 450 + j * 0.28) % 1 : 1 - a.shake;
          const x = a.x + (j % 2 ? 1 : -1) * (a.w * 0.68 + q * 66);
          const y = a.y - (a.k === "pip" ? 90 : 24) + q * 84 - j * 11;
          splashes.push(e(x, y, 4, 8, "#5ec1f6", 'stroke="#fafaff" stroke-width="2"'));
        }
      }
    }
    el("splash").innerHTML = splashes.join("");
    frame = requestAnimationFrame(tick);
  }
  return {
    enter,
    cancel,
    stop() {
      cancel();
      cancelAnimationFrame(frame);
    },
  };
})();

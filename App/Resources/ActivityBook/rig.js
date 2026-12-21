"use strict";
const el = (id) => document.getElementById(id),
  stage = el("stage"),
  scene = el("scene"),
  S = Math.sin,
  C = Math.cos,
  clamp = (x, l, h) => Math.min(h, Math.max(l, x));
const path = (d, fill, s = "") => '<path d="' + d + '" fill="' + fill + '" ' + s + "/>",
  e = (x, y, w, h, f, s = "") =>
    '<ellipse cx="' + x + '" cy="' + y + '" rx="' + w + '" ry="' + h + '" fill="' + f + '" ' + s + "/>",
  none = 'stroke="none"',
  ink = "#30172b",
  cream = "#fff4db",
  pink = "#ff8372",
  skin = "#ffac70",
  hair = "url(#hair)",
  fur = "url(#fur)",
  dress = "url(#gown)",
  use = (id, x = 0, y = 0, r = 0, k = 1, c = "#fff9eb") =>
    '<use href="#' +
    id +
    '" transform="translate(' +
    x +
    " " +
    y +
    ") rotate(" +
    r +
    ") scale(" +
    k +
    ')" color="' +
    c +
    '"/>',
  group = (id, body, s = "") => '<g id="' + id + '" ' + s + ">" + body + "</g>",
  both = (fn) =>
    [-1, 1].map((i, j) => '<g transform="scale(' + i + ' 1)">' + fn(i, j) + "</g>").join("");
const legs = both(
  () =>
    path("M13 236L29 366Q40 382 63 365L65 222Z", skin) +
    path("M25 313Q41 319 64 310L66 364L28 368Z", cream) +
    path("M27 353Q37 346 48 353Q61 337 75 350Q105 370 78 385Q48 397 24 383Q15 375 27 353Z", "#563452") +
    path("M28 353Q42 359 54 350L67 359Q55 376 32 367Z", cream, 'stroke-width="3"') +
    e(70, 361, 7, 5, "#f4bd37", 'stroke-width="2.4"'),
);
const wings = both((i, j) =>
  group(
    "wing" + j,
    path(
      "M43 127Q116 30 156 70Q188 106 102 154Q163 160 132 201Q92 229 42 172Z",
      "#95f3de",
      'stroke="#386679"',
    ) +
      path(
        "M62 152Q138 113 143 82M68 158Q108 163 120 184",
        "none",
        'stroke="#ebffef" stroke-width="7"',
      ),
    'opacity=".87"',
  ),
);
const arm = both((i, j) =>
  group(
    "arm" + j,
    path(
      "M-15 3Q-27 46-11 86Q-15 88-18 99Q-22 109-13 109Q-10 132 10 127Q24 124 17 110Q28 109 19 94L12 83Q2 42 15 7Z",
      skin,
    ) +
      path("M-5 118Q-7 124-3 126M6 117Q3 124 8 126", "none", 'stroke-width="2.8"') +
      path("M-25 9C-35-27 22-45 30-6Q36 8 25 23Q-4 32-23 19Z", dress) +
      path("M-23 18Q-4 28 25 19L26 29Q3 37-24 28Z", cream, 'stroke-width="3"'),
  ),
);
const skirt = group(
  "skirt",
  path(
    "M-57 155Q-102 175-135 234Q-147 261-115 258Q-108 287-69 276Q-46 303-11 283Q18 305 48 280Q89 292 103 264Q144 272 140 238Q106 185 57 155Z",
    cream,
  ) +
    path(
      "M-51 148Q-106 179-135 233Q-121 249-96 242Q-78 267-43 258Q-26 279 5 266Q41 279 65 257Q96 264 109 243Q131 246 138 230Q93 165 47 148Z",
      dress,
    ) +
    path(
      "M-94 241Q-84 214-57 190Q-88 232-76 244ZM-42 258Q-37 220-20 202Q-34 239-22 261ZM65 255Q60 211 37 196Q57 234 49 256ZM110 242Q97 211 71 193Q98 222 90 248Z",
      "#9263c1",
      none,
    ) +
    [-100, -55, 0, 55, 100]
      .map(
        (x, i) =>
          '<g fill="#fff1ad" stroke="none">' +
          use("star", x, 231 - Math.abs(x) * 0.28, 0, 0.57) +
          "</g>",
      )
      .join(""),
);
const bodice =
  path("M-68 103Q-67 85-23 82L-21 57H21L24 81Q73 85 70 111L48 156H-49Z", skin) +
  path("M-64 102L-27 83Q0 120 26 83L64 102L49 163Q0 177-49 163Z", dress) +
  path(
    "M-22 80Q-14 98 0 100Q19 94 22 80L56 90Q41 137 0 109Q-41 137-56 90Z",
    cream,
    'stroke-width="3.5"',
  ) +
  path("M-51 148Q0 159 51 148V164Q0 174-51 164Z", "#7c50a5", 'stroke-width="3.5"') +
  use("daisy", 0, 158, 5, 0.56);
const backHair = path(
  "M-112-8Q-168-110-51-125Q37-167 99-96Q143-67 130 5Q137 60 182 29Q169 83 125 80Q125 98 150 99Q116 122 68 90Q44 105 0 94Q-56 110-85 92Q-133 117-157 80Q-128 86-120 61Q-163 66-174 17Q-125 52-112-8Z",
  hair,
);
const wild = group(
  "wild",
  Array.from(
    { length: 12 },
    (_, j) =>
      '<g transform="rotate(' +
      (-115 + j * 21) +
      ')">' +
      path("M-28-81Q-48-173 14-169Q-17-159 4-136Q45-91 22-72Z", hair) +
      "</g>",
  ).join("") +
    e(0, -25, 132, 112, hair, none) +
    use("daisy", -113, -91, 18, 0.58) +
    use("daisy", 39, -150, -14, 0.58) +
    use("daisy", 120, -78, 33, 0.58),
);
const ears = both(
  () => e(112, 24, 24, 26, skin) + path("M116 25Q122 12 127 24", "none", 'stroke-width="3"'),
);
const face = e(0, -1, 116, 101, "url(#skin)") + both(() => e(82, 39, 17, 9, pink, none));
const fringe =
  path(
    "M-112 22Q-139-22-114-78Q-77-145-9-125Q72-152 115-95Q138-67 157-90Q160-50 121-39Q141-20 121 14Q91 4 87-51Q67-19 7-35Q30-42 24-68Q-23-25-69-46Q-72-8-112 22Z",
    hair,
  ) +
  path(
    "M-81-81Q-50-119-1-107L-17-86L6-91Q-25-64-81-81M41-107Q88-116 105-72Q69-92 41-83Z",
    "#554975",
    none,
  ) +
  group("clipstar", use("star", -99, -58, -13, 2.12), 'fill="#ffde4c" stroke-width="2"');
const eyes = both(
  (i, j) =>
    group(
      "eye" + j,
      e(0, 0, 34, 45, "#fff9ef", 'stroke-width="3.5"') +
        group(
          "cut" + j,
          group(
            "pupil" + j,
            e(0, 0, 18, 26, "url(#iris)", 'stroke-width="2.4"') +
              use("star", -1, 1, 0, 0.71) +
              e(7, -11, 3, 3, "white", none),
            'fill="#fff9ef" stroke="none"',
          ),
          'clip-path="url(#eyeclip)"',
        ) +
        path(
          "M-30-22Q-8-67 28-29Q37-23 44-34Q44-19 33-16Q45-13 46-19Q43-8 34-8Q13-66-30-22Z",
          ink,
          'stroke-width="2"',
        ),
    ) +
    group("closed" + j, path("M-29 2Q0-25 30 1L41-5Q39 3 31 6Q-3-9-29 6Z", ink, 'stroke-width="3"')) +
    group("love" + j, use("heart") + e(-18, -20, 7, 4, "white", none)) +
    group("brow" + j, path("M-23 1Q5-15 24-2Q-7-8-23 5Z", ink, 'stroke-width="3"')),
);
const smile =
  path("M-27 51Q-4 60 28 48Q22 82 3 83Q-17 84-27 51Z", "#792a46", 'stroke-width="3.5"') +
  path("M-11 54L-10 65L-1 65L-1 55M2 55L3 65L13 64L13 53", "white", 'stroke-width="2"') +
  path("M-10 75Q1 66 15 74Q5 87-10 75", "#ff8495", none);
const mouth =
  group("smile", smile) +
  group(
    "grin",
    path("M-48 43Q-4 62 49 38Q41 85 1 86Q-39 85-48 43Z", "#fff9e6") +
      path("M-22 52L-19 77M0 52V85M24 46L21 80", "none", 'stroke-width="2.5"'),
  ) +
  group("oh", e(0, 64, 10, 13, "#68223a", 'stroke-width="3"')) +
  group("proud", path("M-27 58Q-2 78 26 54", "none")) +
  path("M-6 34Q-2 28 4 35", "none", 'stroke-width="3"');
const bunch = both((i, j) =>
  group(
    "bunch" + j,
    use("leaf", -10, 17, 33, 1.8) +
      use("leaf", 8, 5, -8, 1.65) +
      use("leaf", -8, 0, 102, 1.48) +
      use("daisy", 32, -16, -18, 0.78, "#f391c6") +
      use("daisy", 51, 20, 8, 0.84, "#b790e4") +
      use("daisy", -12, 28, 22, 0.82) +
      use("daisy", 12, 7, 33, 1.02, "#ffdc55"),
  ),
);
const extraHair = group(
  "extraHair",
  use("daisy", -65, -110, 11, 0.64) +
    use("daisy", 63, -130, -19, 0.69) +
    use("daisy", 124, -50, 18, 0.53),
);
const head = group(
  "head",
  group("locks", "") +
    group("backHair", backHair) +
    wild +
    ears +
    face +
    eyes +
    mouth +
    group("fringe", fringe) +
    extraHair +
    bunch,
);
const girl = group(
  "girl",
  legs + group("body", wings + arm + skirt + bodice + group("fabric", "") + head),
);
const tail = group(
  "tail",
  path("M41 12Q117 15 114-42Q112-91 144-83Q171-78 157-30Q145 45 47 43Z", fur) +
    path("M117-58Q124-85 143-81Q165-76 159-49L135-47Z", cream, none) +
    path("M112-29L152-18M102-10L138 3", "none", 'stroke="#dc7135" stroke-width="9"'),
);
const catBody = e(0, 14, 76, 73, fur) + e(0, 20, 52, 62, cream, none);
const paw = both(() =>
  group(
    "",
    e(45, 79, 31, 20, cream) + path("M39 98Q37 91 41 85M55 97Q51 90 55 85", "none", 'stroke-width="3"'),
  ),
);
const catEars = both((i, j) =>
  group(
    "catEar" + j,
    path("M-37-14Q-30-25 12-59Q29-71 31-48Q42 6 30 21Z", fur) +
      path("M-16-13Q-3-30 16-43L20 3Z", "#ff9a8e", 'stroke-width="3"'),
  ),
);
const catFace =
  e(0, -15, 102, 83, fur) +
  path(
    "M-57-81Q-37-74-26-56Q-48-60-67-75ZM-18-94L-1-61L10-96ZM40-63Q65-81 64-78L55-82Z",
    "#d66a2e",
    none,
  ) +
  path("M-95 12Q-72 66 0 66Q74 65 96 10Q49 24 13 0Q0-11-13 0Q-57 24-95 12Z", cream, none);
const catEyes = both(
  (i, j) =>
    group(
      "catEye" + j,
      e(0, 0, 32, 34, "#fffdf1", 'stroke-width="3"') +
        group(
          "",
          group("catPupil" + j, e(0, 0, 8, 14, ink, none) + e(-2, -6, 2, 3, "white", none)),
          'clip-path="url(#cateyeclip)"',
        ) +
        group(
          "lid" + j,
          path("M-33-10L-32-35L32-35L35-8Z", fur, none) +
            path("M-34-9L34-5", "none", 'stroke-width="5"') +
            path("M-36-11L-32-40H36L35-7Z", "#ffa94c", none),
        ),
    ) +
    group("catClosed" + j, path("M-27 2Q-5-26 27 1", "none", 'stroke-width="6"')) +
    path("M83 4L120-5M83 17L119 25M80 27L104 42", "none", 'stroke-width="3.6"'),
);
const bow =
  path("M0 65Q-51 31-56 60Q-62 102-40 97L0 77Q60 117 56 78Q61 32 30 51Z", "#1fc6b4") +
  e(0, 71, 14, 15, "#5ce4cf", 'stroke-width="3.7"');
const kitty = group(
  "kitty",
  tail +
    catBody +
    group(
      "catHead",
      catEars +
        catFace +
        catEyes +
        path("M-10 8Q0 4 10 8Q2 23-2 19Z", "#ff95a1", 'stroke-width="3"') +
        group("kittymouth", path("M0 18L-8 27M0 18L8 27", "none", 'stroke-width="3"')) +
        group("kittygasp", e(0, 32, 11, 12, "#82223b", 'stroke-width="3"')) +
        bow,
    ) +
    paw,
);
const straw =
  path("M-121 -37Q-116 -145 -14 -144Q103 -147 118 -45L110 -12L-105 -11Z", "url(#velvet)") +
  path("M-95-86Q-66-136 11-132Q-73-106-95-86", "#ffa1ad", none) +
  path("M-118-64Q-15-96 116-64L122-22H-120Z", "#9751a2") +
  path("M-113-60Q-36-83 60-70Q-50-71-114-45Z", "#c582cf", none);
const brim = group(
  "brim",
  path("M-205 47C-163-79 149-89 204 29Q215 64 161 55Q-30 8-158 65Q-220 80-205 47Z", "#ba354c") +
    path(
      "M-207 47C-176-49-71-64 6-63C133-65 191-20 205 29Q216 61 173 47Q62-3-51 8Q-119 12-180 58Q-213 81-207 47Z",
      "url(#velvet)",
    ) +
    path("M-184 27Q-101-20-44-11Q-117-7-182 38Z", "#ff9a9c", none) +
    path("M-172 16Q-91-78 76-46", "none", 'stroke="#ffb4ad" stroke-width="7"'),
);
const ribbon = group(
  "ribbon",
  path("M-104-46Q-148-64-158-2L-167 17L-149 9L-138 23Q-117-10-104-46Z", "#8950ae") +
    path(
      "M-98-47Q-163-24-169-59Q-183-101-149-93Q-117-86-98-61Q-74-112-55-89Q-36-57-98-47Z",
      "#b881df",
    ) +
    e(-103, -56, 16, 17, "#d2a0ee") +
    path("M-123-63L-147-72M-81-65L-69-73", "none", 'stroke="#77478f"') +
    use("leaf", -41, -69, -35, 1.05) +
    use("leaf", 12, -76, 30, 1) +
    use("daisy", -57, -78, 15, 0.89) +
    use("daisy", 7, -86, -12, 0.66) +
    use("daisy", -30, -63, -8, 0.57, "#ffd34a"),
);
const hat = group(
  "hat",
  path("M-198 66Q-214-39-116-61Q-89-168 21-148Q124-139 133-56Q200-42 207 63Z", "transparent", none) +
    straw +
    brim +
    ribbon,
  'tabindex="0" role="button" aria-label="Flower hat. Tap to move it, or drag it onto Pip and Bean."',
);
scene.innerHTML =
  girl +
  kitty +
  group(
    "hint",
    use("sparkle", -188, -61, 5, 1.4) +
      use("sparkle", -217, -24, 35, 0.72) +
      use("sparkle", 136, -104, 20, 1.2),
    'pointer-events="none"',
  ) +
  hat;
const dom = Object.fromEntries([...document.querySelectorAll("[id]")].map((n) => [n.id, n]));
function at(id, x, y, r = 0, s = 1, sy = s) {
  dom[id].setAttribute(
    "transform",
    "translate(" + x + " " + y + ") rotate(" + r + ") scale(" + s + " " + sy + ")",
  );
}
function show(id, yes) {
  const n = dom[id];
  if (n.style.display !== (yes ? "" : "none")) n.style.display = yes ? "" : "none";
}
let ac,
  audible = true;
function unlock() {
  if (!audible) return;
  try {
    ac = ac || new (window.AudioContext || window.webkitAudioContext)();
    if (ac.state !== "running") ac.resume();
  } catch {}
}
function tone(a, b, d, v = 0.05, wait = 0, type = "sine") {
  if (!ac || !audible) return;
  let t = ac.currentTime + wait,
    o = ac.createOscillator(),
    g = ac.createGain();
  o.type = type;
  o.frequency.setValueAtTime(a, t);
  o.frequency.exponentialRampToValueAtTime(b, t + d);
  g.gain.setValueAtTime(0.0001, t);
  g.gain.exponentialRampToValueAtTime(v, t + 0.012);
  g.gain.exponentialRampToValueAtTime(0.0001, t + d);
  o.connect(g);
  g.connect(ac.destination);
  o.start(t);
  o.stop(t + d + 0.01);
}
function cloth() {
  if (!ac || !audible) return;
  let a = ac.createBuffer(1, Math.floor(ac.sampleRate * 0.31), ac.sampleRate),
    d = a.getChannelData(0);
  for (let i = 0; i < d.length; i++)
    d[i] = (Math.random() * 2 - 1) * S((Math.PI * i) / d.length) ** 2 * 0.18;
  let o = ac.createBufferSource(),
    f = ac.createBiquadFilter();
  f.type = "bandpass";
  f.frequency.value = 720;
  f.frequency.exponentialRampToValueAtTime(250, ac.currentTime + 0.3);
  o.buffer = a;
  o.connect(f);
  f.connect(ac.destination);
  o.start();
}
function mew() {
  tone(490, 846, 0.19, 0.055, 0, "triangle");
  tone(832, 463, 0.29, 0.045, 0.153, "triangle");
}
function sparkle(x, y, n = 9, flowers = false) {
  for (let i = 0; i < n; i++) {
    const angle = (6.283 * i) / n + 0.07,
      l = 70 + Math.random() * 96;
    const p = document.createElementNS("http://www.w3.org/2000/svg", "g");
    p.innerHTML = use(flowers ? "daisy" : "sparkle", 0, 0, 0, flowers ? 0.38 : 1);
    dom.fx.append(p);
    const start = performance.now();
    function tick(time) {
      const f = clamp((time - start) / 740, 0, 1);
      if (f >= 1) {
        p.remove();
        return;
      }
      const q = f * (2 - f);
      p.setAttribute(
        "transform",
        "translate(" +
          (x + l * C(angle) * q) +
          " " +
          (y + l * S(angle) * q - 50 * q + 88 * f * f) +
          ") rotate(" +
          f * 180 +
          ") scale(" +
          Math.sin(Math.PI * Math.sqrt(f)) +
          ")",
      );
      requestAnimationFrame(tick);
    }
    requestAnimationFrame(tick);
  }
}
const presets = {
  home: [766, 214, -8],
  pip: [392, 197, -8],
  low: [392, 310, 0],
  bean: [850, 382, 6],
  hide: [850, 492, 0],
};
let mode,
  drag,
  lowAt,
  burst,
  wildAt,
  peekAt,
  peek,
  now = 0,
  x,
  y,
  r,
  vx,
  vy,
  vr,
  angle,
  prev,
  flex,
  shock,
  pet,
  primp,
  smileUntil,
  started,
  hop,
  pointing,
  flinch;
function reset() {
  mode = "home";
  drag = null;
  lowAt = wildAt = peekAt = Infinity;
  burst = peek = started = false;
  [x, y, r] = presets.home;
  vx = vy = vr = angle = flex = shock = pet = primp = smileUntil = hop = flinch = 0;
  stage.classList.remove("grab");
  dom.fx.replaceChildren();
}
reset();
function setMode(next) {
  if (next === mode) return;
  if (mode === "low") {
    if (burst) {
      wildAt = now;
      shock = 1;
      tone(186, 678, 0.23, 0.039, 0, "triangle");
      sparkle(392, 258, 9, true);
    }
    burst = false;
    lowAt = Infinity;
  }
  if (mode === "hide") {
    peek = false;
    peekAt = Infinity;
  }
  mode = next;
  if (next === "low") {
    lowAt = now;
    wildAt = Infinity;
  }
  if (next === "hide") peekAt = now;
  if (next === "pip") wildAt = Infinity;
}
function settle(next, tilt = 0) {
  if (next === "pip" || next === "low") removeCrown("pip");
  if (next === "bean" || next === "hide") removeCrown("bean");
  setMode(next);
  angle = tilt;
  started = true;
  flex = 0.8;
  cloth();
  if (next === "pip" || next === "bean") {
    tone(245, 135, 0.17, 0.055);
    if (next === "bean") mew();
  }
  if (next === "hide") tone(185, 102, 0.15);
  saveDress();
}
function destination(xx, yy) {
  if (xx >= 220 && xx < 572 && yy < 469) return yy >= 286 ? "low" : "pip";
  if (xx >= 682 && xx < 1038 && yy >= 278 && yy < 648) return yy >= 444 ? "hide" : "bean";
  return "home";
}
function cycle() {
  settle({ home: "pip", pip: "low", low: "bean", bean: "hide", hide: "home" }[mode]);
}
function point(ev) {
  const p = stage.createSVGPoint();
  p.x = ev.clientX;
  p.y = ev.clientY;
  return p.matrixTransform(stage.getScreenCTM().inverse());
}
stage.addEventListener("pointerdown", (ev) => {
  if (currentPage !== "dress") return;
  if (drag || ev.button !== 0) return;
  unlock();
  const p = point(ev);
  const isHat = !!ev.target.closest("#hat");
  if (!isHat) {
    if (selectCostume(ev)) return;
    if (ev.target.closest("#kitty")) {
      pet = now + 0.87;
      hop = 1;
      mew();
      sparkle(858, 445, 5);
    }
    if (ev.target.closest("#girl") && mode !== "low") {
      smileUntil = now + 0.76;
      tone(436, 695, 0.18, 0.043);
      tone(577, 720, 0.13, 0.038, 0.16);
      sparkle(390, 245, 6);
    }
    return;
  }
  ev.preventDefault();
  stage.setPointerCapture(ev.pointerId);
  drag = {
    id: ev.pointerId,
    ox: x,
    oy: y,
    px: p.x,
    py: p.y,
    oldMode: mode,
    oldAngle: angle,
    moved: false,
    t: performance.now(),
    vel: 0,
    initWild: wildAt,
    initBurst: burst,
  };
  stage.classList.add("grab");
  started = true;
  cloth();
});
stage.addEventListener("pointermove", (ev) => {
  if (!drag || ev.pointerId !== drag.id) return;
  const p = point(ev),
    dx = p.x - drag.px,
    dy = p.y - drag.py;
  if (!drag.moved && Math.hypot(dx, dy) < 7) return;
  drag.moved = true;
  const nx = clamp(drag.ox + dx, 116, 1084),
    ny = clamp(drag.oy + dy, 112, 739);
  const tm = performance.now(),
    dt = Math.max(8, tm - drag.t);
  drag.t = tm;
  drag.vel = clamp(((nx - x) * 0.14) / dt, -0.23, 0.23);
  flex = clamp(flex + (ny - y) * 0.017, -1, 1);
  x = nx;
  y = ny;
  vx = vy = 0;
  let d = destination(x, y);
  if (
    (d === "low" || d === "hide") &&
    Math.abs(x - presets[d][0]) < 100 &&
    Math.abs(y - presets[d][1]) < 62
  )
    setMode(d);
  else setMode("held");
});
function release(ev, cancel = false) {
  if (!drag || drag.id !== ev.pointerId) return;
  const d = drag;
  drag = null;
  stage.classList.remove("grab");
  if (cancel) {
    mode = d.oldMode;
    angle = d.oldAngle;
    wildAt = d.initWild;
    burst = d.initBurst;
    peek = false;
    peekAt = mode === "hide" ? now : Infinity;
    lowAt = mode === "low" ? now : Infinity;
    return;
  }
  if (!d.moved) {
    cycle();
    return;
  }
  const dest = destination(x, y),
    tilt = dest === "home" ? 0 : clamp((x - presets[dest][0]) * 0.095, -11, 11);
  settle(dest, tilt);
}
stage.addEventListener("pointerup", (ev) => release(ev));
for (const ev of ["lostpointercapture", "pointercancel"])
  stage.addEventListener(ev, (e) => release(e, true));
window.addEventListener("blur", () => {
  if (drag) release({ pointerId: drag.id }, true);
});
el("hat").addEventListener("keydown", (e) => {
  if ((e.key === "Enter" || e.key === " ") && !e.repeat) {
    e.preventDefault();
    unlock();
    cycle();
  }
});

el("sound").onclick = () => {
  audible = !audible;
  saveMute();
  el("sound").setAttribute("aria-pressed", String(audible));
  if (audible) {
    unlock();
    tone(440, 685, 0.18);
  } else if (ac) {
    ac.close();
    ac = null;
  }
};
const lerp = (a, b, f) => a + (b - a) * f;
let last = 0,
  raise = 0,
  turn = 0,
  duck = 0,
  bb = 0;
let dressRAF;
function render(ms) {
  let dt = Math.min(0.032, (ms - last) * 0.001 || 0.016);
  last = ms;
  if (document.hidden || currentPage !== "dress") return;
  now += dt;
  const t = now,
    ease = 1 - Math.exp(-dt * 12);
  if (!drag) {
    const [tx, ty, tr] = presets[mode];
    vx += ((tx - x) * 215 - vx * 26) * dt;
    vy += ((ty - y) * 215 - vy * 26) * dt;
    x += vx * dt;
    y += vy * dt;
    vr += ((tr + angle - r) * 165 - vr * 18) * dt;
    r += vr * dt;
  } else {
    drag.vel *= Math.exp(-dt * 9);
    r = lerp(r, drag.vel * 57, ease);
    vr = 0;
  }
  flex *= Math.exp(-dt * 7);
  shock *= Math.exp(-dt * 3.2);
  hop *= Math.exp(-dt * 3);
  const low = mode === "low",
    wear = mode === "pip",
    onCat = mode === "bean" || mode === "hide",
    hiding = mode === "hide";
  const downTime = t - lowAt;
  if (low && !burst && downTime > 1.18) {
    burst = true;
    flinch = t + 0.69;
    sparkle(392, 340, 19, true);
    [0, 0.084, 0.158].forEach((s, j) => tone(270 + j * 91, 630 + j * 186, 0.122, 0.075, s));
  }
  if (hiding && !peek && t - peekAt > 0.81) {
    peek = true;
    mew();
    hop = 0.58;
    sparkle(850, 485, 5);
  }
  const wave = S(t * 2.75),
    wild = t >= wildAt,
    blink = t % 4.6 < 0.112,
    catBlink = (t + 0.9) % 5.1 < 0.14;
  const alarm = (low && downTime < 1.4) || flinch > t;
  const delighted = !low && ((hiding && peek) || smileUntil > t);
  const danger = x > 620 && Math.abs(x - 850) < 166 && Math.abs(y - 374) < 176;
  const reach = (drag && !low && x < 638 && y < 410) || (mode === "home" && !started);
  raise = lerp(raise, reach ? 1 : low ? 0.67 : 0, ease);
  turn = lerp(turn, wear ? -7 : low ? 0 : clamp((x - 392) * 0.016, -7, 9), ease);
  const bounce = 3 * wave + (wear ? 2 : 0) + shock * 10 * S(t * 30),
    by = 310 + bounce;
  const posing = t - poseAt,
    twirl = posing < 0.88 ? Math.cos((2 * Math.PI * posing) / 0.88) : 1;
  at("girl", 392, 310 - 22 * Math.sin(Math.PI * Math.min(1, posing / 0.88)), 0, twirl, 1);
  at("body", 0, bounce);
  at("head", 0, 0, turn, 1 + shock * 0.06, 1 - shock * 0.1);
  el("mirror").style.display = mode === "home" && !drag ? "none" : "";
  el("mirrorHat").style.display = wear || low ? "" : "none";
  at("skirt", 0, 0, wave * 1.2 + skirtKick);
  skirtKick *= Math.exp(-dt * 5);
  for (let j = 0; j < 2; j++) {
    const side = j ? 1 : -1;
    at("wing" + j, 0, 0, -2 + 4 * S(t * 6 + j * 0.5));
    at("arm" + j, 62, 109, -48 - raise * (low ? 60 : j ? 61 : 8) + 4 * S(t * 2 + j) + shock * 13);
    const ax = side * 48,
      ay = 1;
    const dx = (x - 392 - ax) * side,
      dy = y - by - ay,
      dist = Math.hypot(dx, dy) || 1;
    const gx = wild ? 0 : (dx / dist) * 13,
      gy = wild ? -16 : (dy / dist) * 15;
    at("eye" + j, 48, 1, 9);
    at("pupil" + j, gx, gy);
    at("closed" + j, 48, 7, 5);
    at("love" + j, 48, 5, 10, 0.94 + 0.05 * wave);
    at("brow" + j, 46, -46 + (wild ? (j ? 4 : -8) : 0), wild ? 21 : -8);
    const shut = blink || wear || primp > t;
    show("eye" + j, !shut && !delighted && !low);
    show("closed" + j, shut && !delighted && !low);
    show("love" + j, delighted && !low);
    show("bunch" + j, burst);
    if (burst)
      at(
        "bunch" + j,
        104,
        63,
        6 * wave,
        1.19 + 0.14 * Math.exp(-(downTime - 1.18) * 5) * S((downTime - 1.18) * 32),
      );
  }
  show("extraHair", wild);
  at("backHair", 0, low ? 17 : 0, 0, low ? 0.9 : 1, low ? 0.75 : 1);
  at("fringe", 0, low ? 18 : 0, 0, low ? 0.81 : 1, low ? 0.73 : 1);
  show("wild", wild);
  if (wild) at("wild", 0, 0, shock * 8 * wave, 1.23 + shock * S(t * 32) * 0.11);
  show("smile", (!low && !wild && !wear) || delighted);
  show("grin", burst && !delighted);
  show("oh", (wild || (low && !burst)) && !delighted);
  show("proud", wear && !delighted);
  at("kitty", 850, 506);
  duck = lerp(duck, hiding ? (peek ? 48 : 69) : 0, ease);
  bb = lerp(bb, alarm ? -15 : pet > t ? -12 : 0, ease);
  at(
    "catHead",
    0,
    -41 + duck + bb + 2 * S(3 * t) - hop * 14,
    alarm ? 6 : onCat ? 0 : -4,
    1,
    hiding ? 0.78 : 1,
  );
  at("tail", 12, 25 + S(t * 3) * 4, -14 + S(t * 3.8) * 14, 1);
  for (let j = 0; j < 2; j++) {
    const side = j ? 1 : -1,
      dx = (x - 850 - 42 * side) * side,
      dy = y - 452 - duck,
      dist = Math.max(1, Math.hypot(dx, dy));
    at("catEar" + j, 55, -64, danger ? 19 + S(t * 4) * 5 : 3 + 4 * S(t * 3.2 + j));
    at("catEye" + j, 39, -13, -3);
    at("catPupil" + j, (dx / dist) * 14, alarm || drag ? (dy / dist) * 15 : (dy / dist) * 6 + 4);
    at("catClosed" + j, 39, -11, 0);
    show("catClosed" + j, catBlink || t < pet || (wild && t - wildAt < 1.25 && !onCat));
    show("catEye" + j, !(catBlink || t < pet || (wild && t - wildAt < 1.25 && !onCat)));
    at("lid" + j, 0, j ? 0 : -8, j ? 9 : -4);
    show("lid" + j, !alarm && !drag && (!danger || onCat));
  }
  show("kittymouth", !alarm);
  show("kittygasp", alarm);
  const wig = low && !burst && downTime > 0.48 ? S(t * 39) * Math.min(1, (downTime - 0.48) * 2.8) : 0;
  const up = hiding && peek ? -43 + wave * 3 : 0;
  at(
    "hat",
    x + wig * 2,
    y + up + (mode === "home" && !drag ? S(t * 2) * 3 : 0),
    r + wig * 1.3 + (drag ? 0 : wave * 0.65),
    1,
    1,
  );
  at("brim", 0, 0, 0, 1, 1 + flex * 0.2 + clamp(vy * 0.00015, -0.18, 0.18));
  at("ribbon", 0, -flex * 6, wig * 4);
  show("hint", mode === "home" && !drag);
  at("hint", x, y, r, 1 + 0.05 * S(t * 4));
  dom.hint.style.opacity = 0.64 + 0.36 * S(t * 4);
  props.animate();
  dressRAF = requestAnimationFrame(render);
}

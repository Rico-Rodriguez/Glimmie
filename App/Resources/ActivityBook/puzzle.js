"use strict";
// Pieces share a coordinate system. A group's dx/dy is its translation
// from the assembled image. Joins require a common edge and alignment.
const jigsaw = (() => {
  const panel = el("lake"),
    picture = new Image();
  panel.innerHTML =
    '<canvas width="1800" height="1200" aria-label="Swan lake jigsaw"></canvas><div class="strip" id="counts"><button data-n="6">6</button><button data-n="12">12</button><button data-n="24">24</button><button id="guide" aria-label="Hold to see picture"></button></div>';
  const choices = [
    { id: "lake", url: "lake.png", label: "Swan lake" },
    ...["Fitting room", "Picnic", "Boat ride", "Wings"].map((label, i) => ({
      id: "scene" + i,
      label,
      url: "worlds.png",
      i,
    })),
    ...(window.bookGallery || []).map((a, i) => ({
      id: "art" + a.id,
      label: "Drawing " + (i + 1),
      url: "data:image/jpeg;base64," + a.jpeg,
    })),
  ];
  let selected = choices[0];
  const key = (n) => (selected.id === "lake" ? String(n) : selected.id + "-" + n);
  const picker = document.createElement("div");
  picker.id = "picturePicker";
  picker.hidden = true;
  const openPicker = document.createElement("button");
  openPicker.id = "pictures";
  openPicker.setAttribute("aria-label", "Choose puzzle picture");
  openPicker.innerHTML =
    '<svg viewBox="0 0 40 40" fill="none" stroke="#523950" stroke-width="3"><rect x="3" y="4" width="34" height="32" rx="6" fill="#99e2f0"/><circle cx="14" cy="14" r="5" fill="#ffda4a"/><path d="M4 30L14 21L21 26L29 16L36 27V33H5Z" fill="#a0de83"/></svg>';
  panel.append(openPicker, picker);
  function thumbnail(button, c) {
    button.style.backgroundImage = 'url("' + c.url + '")';
    button.style.backgroundSize = c.i === undefined ? "cover" : "203% 203%";
    button.style.backgroundPosition =
      c.i === undefined ? "center" : (c.i % 2) * 100 + "% " + (c.i > 1 ? 100 : 0) + "%";
  }
  function select(c) {
    selected = c;
    picture.src = c.url;
    thumbnail(el("guide"), c);
    cv.setAttribute("aria-label", c.label + " jigsaw");
    for (const b of picker.children) b.setAttribute("aria-pressed", b.dataset.picture === c.id);
  }
  openPicker.onclick = () => {
    cancel();
    picker.hidden = !picker.hidden;
    cloth();
  };
  for (const c of choices) {
    const b = document.createElement("button");
    b.dataset.picture = c.id;
    b.setAttribute("aria-label", c.label);
    thumbnail(b, c);
    picker.append(b);
    b.onclick = () => {
      picker.hidden = true;
      select(c);
      load(count);
      save();
      cloth();
    };
  }
  function drawPhoto(x, y, width, height) {
    const i = selected.i;
    if (i === undefined) {
      if (selected.id === "lake") g.drawImage(picture, x, y, width, height);
      else {
        g.fillStyle = "#fff6e1";
        g.fillRect(x, y, width, height);
        const w = (height * 4) / 3;
        g.drawImage(picture, x + (width - w) / 2, y, w, height);
      }
    } else {
      const w = picture.naturalWidth / 2,
        h = picture.naturalHeight / 2;
      g.drawImage(picture, (i % 2) * w + 4, (i > 1 ? h : 0) + 4, w - 8, h - 8, x, y, width, height);
    }
  }
  const cv = panel.querySelector("canvas"),
    g = cv.getContext("2d");
  const W = 740,
    H = 493,
    slots = { 6: [3, 2], 12: [4, 3], 24: [6, 4] };
  let count,
    nx,
    ny,
    w,
    h,
    tiles,
    groups,
    dragging,
    guide = false,
    done = false,
    frame = 0,
    ripples = [];
  function edge(p, x, y, ax, ay, sign) {
    const u = (a, d = 0) => [x + ax * a - ay * sign * d, y + ay * a + ax * sign * d];
    if (sign) {
      p.lineTo(...u(0.37));
      p.bezierCurveTo(...u(0.49), ...u(0.32, 0.21), ...u(0.5, 0.21));
      p.bezierCurveTo(...u(0.68, 0.21), ...u(0.51), ...u(0.63));
    }
    p.lineTo(...u(1));
  }
  function tile(k) {
    const col = k % nx,
      row = Math.floor(k / nx),
      x = w * col,
      y = row * h,
      p = new Path2D();
    const dir = (q) => ((Math.imul(q + 7, 2654435761) >>> 29) % 2 ? 1 : -1);
    p.moveTo(x, y);
    edge(p, x, y, w, 0, row ? -dir(2 * (k - nx)) : 0);
    edge(p, x + w, y, 0, h, col < nx - 1 ? dir(2 * k + 1) : 0);
    edge(p, x + w, y + h, -w, 0, row < ny - 1 ? dir(2 * k) : 0);
    edge(p, x, y + h, 0, -h, col ? -dir(2 * (k - 1) + 1) : 0);
    p.closePath();
    return { x, y, col, row, p };
  }
  function neighbors(a, b) {
    return Math.abs(tiles[a].col - tiles[b].col) + Math.abs(tiles[a].row - tiles[b].row) === 1;
  }
  function place() {
    let order = tiles.map((_, i) => i);
    for (let i = count - 1; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1));
      [order[i], order[j]] = [order[j], order[i]];
    }
    if (order.every((k, i) => k === i)) order.reverse();
    groups = order.map((k, i) => ({
      ids: [k],
      dx: (((i % nx) + 0.5) * 1160) / nx + 20 - w / 2 - tiles[k].x,
      dy: 120 + ((Math.floor(i / nx) + 0.5) * 644) / ny - h / 2 - tiles[k].y,
    }));
  }
  function valid(list) {
    if (!Array.isArray(list) || !list.every((a) => Array.isArray(a?.ids))) return false;
    const ids = list.flatMap((a) => a?.ids || []);
    return (
      ids.length === count &&
      new Set(ids).size === count &&
      ids.every((i) => Number.isInteger(i) && i >= 0 && i < count) &&
      list.every((a) => {
        if (!a.ids.length || !Number.isFinite(a.dx) || !Number.isFinite(a.dy)) return false;
        const connected = new Set([a.ids[0]]);
        for (const i of connected) for (const k of a.ids) if (neighbors(i, k)) connected.add(k);
        return connected.size === a.ids.length;
      })
    );
  }
  function save() {
    if (dragging) return;
    const old = { ...book.puzzle?.layouts };
    for (const k of Object.keys(old))
      if (k.startsWith("art") && !choices.some((c) => k.startsWith(c.id + "-"))) delete old[k];
    book.puzzle = {
      count,
      picture: selected.id,
      layouts: { ...old, [key(count)]: groups.map((a) => ({ ...a, ids: [...a.ids] })) },
    };
    changed();
  }
  function load(n) {
    cancel();
    ripples = [];
    count = n;
    [nx, ny] = slots[n];
    w = W / nx;
    h = H / ny;
    tiles = Array.from({ length: n }, (_, k) => tile(k));
    const list = book.puzzle?.layouts?.[key(n)];
    if (valid(list)) {
      groups = list.map((a) => ({ ...a, ids: [...a.ids] }));
      for (const a of groups) keep(a, a.dx, a.dy);
    } else place();
    done = groups.length === 1;
    panel.querySelectorAll("[data-n]").forEach((b) => {
      b.setAttribute("aria-pressed", Number(b.dataset.n) === count);
    });
    draw();
  }
  function draw() {
    g.setTransform(1.5, 0, 0, 1.5, 0, 0);
    g.clearRect(0, 0, 1200, 800);
    if (!picture.naturalWidth) return;
    for (const a of groups) {
      g.save();
      g.translate(a.dx, a.dy);
      if (done) {
        drawPhoto(0, 0, W, H);
        for (const r of ripples) {
          const age = (performance.now() - r.t) / 1000;
          g.save();
          g.globalAlpha = clamp(1 - age / 1.35, 0, 1);
          g.beginPath();
          g.ellipse(r.x, r.y, 1 + age * 115, 1 + age * 34, 0, 0, Math.PI * 2);
          g.strokeStyle = "#fffcbd";
          g.lineWidth = 3;
          g.stroke();
          g.restore();
        }
      } else
        for (const k of a.ids) {
          const t = tiles[k],
            p = t.p;
          g.save();
          g.translate(0, a === dragging?.a ? 9 : 4);
          g.fillStyle = a === dragging?.a ? "#64373280" : "#ae704f";
          g.fill(p);
          g.restore();
          g.save();
          g.clip(p);
          drawPhoto(0, 0, W, H);
          g.lineWidth = 4;
          g.strokeStyle = "#fff7ddbb";
          g.stroke(p);
          g.restore();
          g.lineWidth = 1.2;
          g.strokeStyle = "#672f46ae";
          g.stroke(p);
        }
      g.restore();
    }
    if (guide) {
      g.fillStyle = "#37243c99";
      g.fillRect(0, 0, 1200, 800);
      g.fillStyle = "#fff8da";
      g.fillRect(158, 111, 884, 602);
      drawPhoto(170, 122, 860, 580);
    }
  }
  function keep(a, dx, dy) {
    const xx = a.ids.map((i) => tiles[i].x),
      yy = a.ids.map((i) => tiles[i].y);
    a.dx = clamp(dx, 12 - Math.min(...xx), 1188 - w - Math.max(...xx));
    a.dy = clamp(dy, 111 - Math.min(...yy), 786 - h - Math.max(...yy));
  }
  function join(a) {
    const limit = Math.min(w, h) * 0.27;
    let hit = false;
    for (;;) {
      const b = groups.find(
        (b) =>
          b !== a &&
          Math.hypot(b.dx - a.dx, b.dy - a.dy) < limit &&
          a.ids.some((i) => b.ids.some((k) => neighbors(i, k))),
      );
      if (!b) break;
      a.ids.push(...b.ids);
      groups.splice(groups.indexOf(b), 1);
      keep(a, b.dx, b.dy);
      hit = true;
    }
    if (hit) {
      tone(200, 85, 0.091, 0.095);
      tone(330, 144, 0.06, 0.036, 0.055);
    }
    if (groups.length === 1) {
      done = true;
      a.dx = (1200 - W) / 2;
      a.dy = 151;
      [392, 493, 587, 784].forEach((f, i) => tone(f, f * 1.01, 0.51, 0.055, 0.13 * i));
      ripple(550, 539);
    }
  }
  function xy(ev) {
    const box = cv.getBoundingClientRect();
    return [((ev.clientX - box.left) * 1200) / box.width, ((ev.clientY - box.top) * 800) / box.height];
  }
  function ripple(x, y) {
    if (y < 151 + H * 0.47 || y > 151 + H || x < 230 || x > 970) return;
    ripples.push({ x: x - 230, y: y - 151, t: performance.now() });
    if (ripples.length > 10) ripples.shift();
    if (!frame) animate();
  }
  function animate() {
    ripples = ripples.filter((r) => performance.now() - r.t < 1350);
    draw();
    frame = ripples.length ? requestAnimationFrame(animate) : 0;
  }
  cv.onpointerdown = (ev) => {
    if (!picker.hidden) {
      picker.hidden = true;
      return;
    }
    if (dragging || guide) return;
    const [x, y] = xy(ev);
    if (done) {
      cv.setPointerCapture(ev.pointerId);
      ripple(x, y);
      tone(400, 850, 0.22, 0.022);
      return;
    }
    g.resetTransform();
    const a = [...groups]
      .reverse()
      .find((a) => a.ids.some((k) => g.isPointInPath(tiles[k].p, x - a.dx, y - a.dy)));
    if (!a) return;
    dragging = { id: ev.pointerId, a, x, y, ox: a.dx, oy: a.dy };
    cv.setPointerCapture(ev.pointerId);
    groups.splice(groups.indexOf(a), 1);
    groups.push(a);
    tone(186, 236, 0.09, 0.033);
    draw();
  };
  cv.onpointermove = (ev) => {
    const [x, y] = xy(ev);
    if (done && cv.hasPointerCapture(ev.pointerId)) {
      ripple(x, y);
      return;
    }
    const d = dragging;
    if (!d || d.id !== ev.pointerId) return;
    keep(d.a, d.ox + x - d.x, d.oy + y - d.y);
    draw();
  };
  cv.onpointerup = (ev) => {
    if (dragging?.id !== ev.pointerId) return;
    const a = dragging.a;
    dragging = null;
    join(a);
    save();
    draw();
  };
  function cancel() {
    if (dragging) {
      dragging.a.dx = dragging.ox;
      dragging.a.dy = dragging.oy;
      dragging = null;
    }
    guide = false;
    if (groups) draw();
  }
  cv.onpointercancel = (ev) => {
    if (dragging?.id === ev.pointerId) cancel();
  };
  cv.onlostpointercapture = (ev) => {
    if (dragging?.id === ev.pointerId) cancel();
  };
  el("guide").onpointerdown = (ev) => {
    if (dragging) return;
    guide = true;
    el("guide").setPointerCapture(ev.pointerId);
    draw();
  };
  el("guide").onlostpointercapture =
    el("guide").onpointerup =
    el("guide").onpointercancel =
      () => {
        guide = false;
        draw();
      };
  panel.querySelectorAll("[data-n]").forEach(
    (b) =>
      (b.onclick = () => {
        const n = Number(b.dataset.n);
        if (n === count) {
          if (done) el("reset").click();
          return;
        }
        load(n);
        save();
        cloth();
      }),
  );
  picture.onload = () => {
    if (groups) draw();
  };
  return {
    enter() {
      picker.hidden = true;
      select(choices.find((c) => c.id === book.puzzle?.picture) || choices[0]);
      load([6, 12, 24].includes(book.puzzle?.count) ? book.puzzle.count : 6);
    },
    stop() {
      cancelAnimationFrame(frame);
      frame = 0;
      cancel();
    },
    cancel,
    key,
    state() {
      return { groups, tiles, w, h, count, done };
    },
  };
})();

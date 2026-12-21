"use strict";
// Each accessory can be passed by hand. Tapping its button still cycles
// through the two owners, so a precise drag is never required.
const props = (() => {
  const ns = "http://www.w3.org/2000/svg";
  let held,
    comb,
    returning,
    bop = -10;
  const ghost = document.createElementNS(ns, "g");
  ghost.setAttribute("pointer-events", "none");
  const pawTip = document.createElementNS(ns, "g");
  pawTip.setAttribute("pointer-events", "none");
  pawTip.innerHTML =
    path("M10 26Q27 38 32 74L-4 79L-24 34Z", fur) +
    e(0, 0, 32, 35, cream) +
    e(0, 9, 14, 12, "#ffafa2", none) +
    [-14, 0, 14].map((x) => e(x, -10 - Math.cos(x / 10) * 5, 5, 7, "#ffafa2", none)).join("");
  scene.append(pawTip, ghost);
  pawTip.style.display = "none";
  function place(x, y, r = 0) {
    ghost.setAttribute("transform", "translate(" + x + " " + y + ") rotate(" + r + ") scale(1.18)");
  }
  function clear() {
    if (held) held.source.style.opacity = "";
    held = comb = returning = null;
    ghost.replaceChildren();
    pawTip.style.display = "none";
    bop = -10;
  }
  function toss(d) {
    returning = { x: d.x, y: d.y, t: now };
    d.source.style.opacity = "";
    held = null;
    bop = now;
    hop = 1;
    peek = true;
    smileUntil = now + 1.1;
    sparkle(825, 484, 7);
    tone(190, 750, 0.11, 0.054);
    tone(745, 200, 0.22, 0.04, 0.095);
    mew();
  }
  function start(ev) {
    if (currentPage !== "dress" || ev.button !== 0) return;
    if (held || comb) {
      ev.stopPropagation();
      return;
    }
    if (drag) return;
    const source = ev.target.closest("#jewels button,[data-worn]");
    if (!source) {
      if (wildAt <= now && ev.target.closest("#girl") && !ev.target.closest("#hat")) {
        const p = point(ev);
        if (p.y < 395) {
          comb = { id: ev.pointerId, p };
          stage.setPointerCapture(ev.pointerId);
          ev.stopPropagation();
        }
      }
      return;
    }
    clear();
    const id = source.dataset.worn || source.id.replace("Pick", "");
    const p = point(ev);
    held = { source, id, p, x: p.x, y: p.y, pointer: ev.pointerId, worn: !!source.dataset.worn };
    source.setPointerCapture(ev.pointerId);
    ev.stopPropagation();
    ev.preventDefault();
  }
  function move(ev) {
    if (comb?.id === ev.pointerId) {
      const p = point(ev);
      if (Math.hypot(p.x - comb.p.x, p.y - comb.p.y) > 57) {
        comb = null;
        wildAt = Infinity;
        primp = now + 0.68;
        cloth();
        sparkle(392, 218, 8, true);
        saveDress();
      }
      return;
    }
    const d = held;
    if (!d || d.pointer !== ev.pointerId) return;
    const p = point(ev);
    if (!d.moved && Math.hypot(p.x - d.p.x, p.y - d.p.y) < 10) return;
    if (!d.moved) {
      d.moved = true;
      ghost.innerHTML = extras[d.id];
      d.source.style.opacity = ".36";
      cloth();
    }
    d.x = p.x;
    d.y = p.y;
    place(d.x, d.y, clamp((p.x - d.p.x) * 0.04, -10, 10));
    if (mode === "hide" && d.id === "crown" && Math.hypot(p.x - 850, p.y - 497) < 133) {
      d.over ??= now;
    } else d.over = null;
  }
  function end(ev, abort = false) {
    if (comb?.id === ev.pointerId) comb = null;
    const d = held;
    if (!d || ev.pointerId !== d.pointer) return;
    if (!abort && d.over != null) {
      toss(d);
      return;
    }
    clear();
    if (abort) return;
    if (!d.moved) {
      if (d.worn && d.id === "wand") magic(style.wand);
      else el(d.id + "Pick").click();
      return;
    }
    const who = d.y > 690 ? 0 : d.x > 190 && d.x < 608 ? 1 : d.x > 665 && d.x < 1064 ? 2 : -1;
    if (who < 0) return;
    if (
      d.id === "crown" &&
      ((who === 1 && ["pip", "low"].includes(mode)) || (who === 2 && mode === "bean"))
    )
      settle("home");
    style[d.id] = who;
    paintLook();
    saveDress();
    cloth();
    if (who === 2) {
      hop = 0.85;
      mew();
    }
    if (who === 1) smileUntil = now + 0.7;
    if (d.id === "wand") magic(who);
  }
  function animate() {
    if (held?.over != null && now - held.over > 0.18) toss(held);
    if (returning) {
      const q = clamp((now - returning.t) / 0.58, 0, 1);
      place(
        lerp(returning.x, 540, q),
        lerp(returning.y, 732, q) - 247 * Math.sin(Math.PI * q),
        q * 340,
      );
      if (q === 1) {
        returning = null;
        ghost.replaceChildren();
      }
    }
    const f = now - bop;
    const tip = mode === "hide" && (f < 0.4 || (!peek && now - peekAt > 0.35));
    pawTip.style.display = tip ? "" : "none";
    if (tip) {
      const s = f < 0.4 ? Math.sin((Math.PI * f) / 0.4) : 0.23;
      pawTip.setAttribute(
        "transform",
        "translate(" + (807 - 60 * s) + " " + (535 - 87 * s) + ") rotate(-24) scale(.85)",
      );
    }
  }
  document.addEventListener("pointerdown", start, true);
  document.addEventListener("pointermove", move, true);
  document.addEventListener("pointerup", (ev) => end(ev), true);
  for (const name of ["pointercancel", "lostpointercapture"])
    document.addEventListener(name, (ev) => end(ev, true), true);
  document.addEventListener(
    "click",
    (ev) => {
      if (ev.detail > 0 && ev.target.closest("#jewels button,[data-worn]")) ev.stopPropagation();
    },
    true,
  );
  return { animate, clear };
})();

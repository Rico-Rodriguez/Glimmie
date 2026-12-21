"use strict";
// Native snapshots are independent of the WebKit data store and of Coloring.
const native = window.webkit?.messageHandlers?.book;
const bookKey = "glimmie.book.v1";
function readBook() {
  try {
    const data = native ? window.bookInitial : JSON.parse(localStorage.getItem(bookKey));
    if (data?.v === 1) return data;
  } catch {}
  return { v: 1 };
}
const book = readBook();
let currentPage = "home",
  undoReset = null;
audible = !(native ? window.bookMuted : book.mute);
el("sound").setAttribute("aria-pressed", String(audible));
function writeBook() {
  const value = JSON.stringify(book);
  if (native) native.postMessage({ action: "save", value });
  else
    try {
      localStorage.setItem(bookKey, value);
    } catch {}
}
function saveMute() {
  book.mute = !audible;
  native?.postMessage({ action: "mute", value: !audible });
  writeBook();
}
function changed() {
  undoReset = null;
  el("reset").classList.remove("undo");
  writeBook();
}
function escapeGrab() {
  props.clear();
  if (drag) release({ pointerId: drag.id }, true);
  if (currentPage === "stickers") picnic.cancel();
  if (currentPage === "puzzle") jigsaw.cancel();
}
function go(page) {
  escapeGrab();
  cancelAnimationFrame(dressRAF);
  picnic.stop();
  jigsaw.stop();
  dom.fx.replaceChildren();
  undoReset = null;
  el("reset").classList.remove("undo");
  if (page === "color" && native) {
    native.postMessage({ action: "coloring" });
    return;
  }
  currentPage = page;
  document.querySelector("main").dataset.page = page;
  if (page === "dress") {
    enterDress();
    dressRAF = requestAnimationFrame(render);
  }
  if (page === "stickers") picnic.enter();
  if (page === "puzzle") jigsaw.enter();
  if (page === "color") window.previewPaint?.();
}
document.querySelectorAll("[data-goto]").forEach((button) => {
  button.onclick = () => {
    cloth();
    go(button.dataset.goto);
  };
});
function putCover(page, jpg) {
  const tile = document.querySelector('[data-goto="' + page + '"]');
  if (!tile || !jpg) return;
  tile.style.backgroundImage = 'url("data:image/jpeg;base64,' + jpg + '")';
  tile.style.backgroundSize = "cover";
  tile.style.backgroundPosition = "center";
}
for (const [page, jpg] of Object.entries(window.bookCovers || {})) putCover(page, jpg);
let savingCover = null;
function finishCover(page, jpg) {
  putCover(page, jpg);
  if (savingCover !== page) return;
  savingCover = null;
  document.querySelector("main").classList.remove("capturing");
  go("home");
}
el("back").onclick = () => {
  cloth();
  if (!native || !window.bookCovers || currentPage === "home") return go("home");
  escapeGrab();
  const page = (savingCover = currentPage);
  document.querySelector("main").classList.add("capturing");
  requestAnimationFrame(() =>
    requestAnimationFrame(() => {
      if (savingCover === page) native.postMessage({ action: "cover", page });
    }),
  );
  setTimeout(() => {
    if (savingCover === page) finishCover(page, "");
  }, 500);
};
el("reset").onclick = () => {
  escapeGrab();
  const key = currentPage === "stickers" && book.indoor ? "party" : currentPage;
  const previous = undoReset;
  if (previous) book[key] = previous.snapshot;
  else {
    undoReset = { snapshot: book[key] };
    if (key === "puzzle" && book.puzzle) {
      const { count, layouts } = book.puzzle;
      const kept = { ...layouts };
      delete kept[jigsaw.key(count)];
      book.puzzle = { count, picture: book.puzzle.picture, layouts: kept };
    } else delete book[key];
  }
  writeBook();
  cloth();
  const pending = previous ? null : undoReset;
  go(currentPage);
  undoReset = pending;
  el("reset").classList.toggle("undo", !!pending);
};
document.addEventListener("pointerdown", unlock, { capture: true });
window.addEventListener("blur", escapeGrab);
document.addEventListener("visibilitychange", () => {
  if (document.hidden) {
    escapeGrab();
    cancelAnimationFrame(dressRAF);
    ac?.suspend();
  } else {
    if (audible) ac?.resume();
    if (currentPage === "dress") {
      cancelAnimationFrame(dressRAF);
      dressRAF = requestAnimationFrame(render);
    }
  }
});
document.addEventListener("keydown", (ev) => {
  if (ev.key === "Escape" && !savingCover) go("home");
});
go("home");

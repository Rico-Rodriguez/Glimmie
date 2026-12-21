// Only the portable browser demo uses this one-page paint table.
// The iOS app opens ColoringGameView and its original gallery instead.
window.previewPaint = (() => {
  let paint;
  return function open() {
    if (paint) return;
    const host = el("drawing");
    host.style.background = "#faf0dc";
    host.innerHTML =
      '<canvas width="1024" height="768" style="position:absolute;left:11%;top:2%;width:78%;height:87%;background:white;border-radius:2%;box-shadow:0 4px #68435333"></canvas><div class="strip" style="bottom:1%;left:0;right:0"></div>';
    const canvas = host.querySelector("canvas");
    const row = host.querySelector(".strip");
    const ctx = canvas.getContext("2d", { willReadFrequently: true });
    const width = canvas.width,
      height = canvas.height;
    const image = new Image();
    const colors = [
      "ff7778",
      "ffad54",
      "ffdf48",
      "91db69",
      "45c7ae",
      "55b6ef",
      "5958c9",
      "ad7cf1",
      "ff90c5",
      "c47855",
      "443450",
      "ffffff",
    ];
    const history = [];
    let active = 8,
      filled;
    function button(name, color, handler) {
      const b = document.createElement("button");
      b.style.cssText = "width:5.6cqw;height:5.6cqw;background:" + color;
      b.setAttribute("aria-label", name);
      b.onclick = handler;
      row.append(b);
      return b;
    }
    function choose(index) {
      active = index;
      [...row.children].forEach((b, i) => (b.style.borderColor = index === i ? "#3d2948" : "white"));
    }
    colors.forEach((c, i) => button("Paint #" + c, "#" + c, () => choose(i)));
    const undo = button("Undo", "white", () => {
      if (history.length) {
        paint = history.pop();
        render();
      }
    });
    undo.innerHTML =
      '<svg viewBox="0 0 32 32"><path d="M13 6L4 13L13 21M4 13H20Q33 14 24 26" stroke="#443450" stroke-width="3.5" fill="none" stroke-linecap="round"/></svg>';
    choose(active);
    function render() {
      ctx.putImageData(paint, 0, 0);
      try {
        localStorage.setItem("glimmie.sample", canvas.toDataURL());
      } catch {}
    }
    image.onload = () => {
      ctx.drawImage(image, 0, 0, width, height);
      paint = ctx.getImageData(0, 0, width, height);
      filled = new Uint32Array(paint.data.buffer.slice(0));
      for (let i = 0; i < filled.length; i++) if ((filled[i] & 255) > 182) filled[i] = 0xffffffff;
      new Uint32Array(paint.data.buffer).set(filled);
      ctx.putImageData(paint, 0, 0);
      let saved;
      try {
        saved = localStorage.getItem("glimmie.sample");
      } catch {}
      if (saved?.startsWith("data:image/png;base64,")) {
        const prior = new Image();
        prior.onload = () => {
          ctx.drawImage(prior, 0, 0);
          paint = ctx.getImageData(0, 0, width, height);
        };
        prior.src = saved;
      }
    };
    image.src = "Pip-and-Bean.png";
    canvas.onpointerdown = (ev) => {
      if (!paint) return;
      const p = point(ev);
      const x = Math.floor(((p.x - 132) * width) / 936),
        y = Math.floor(((p.y - 16) * height) / 696);
      if (x < 0 || y < 0 || x >= width || y >= height) return;
      const i = y * width + x;
      if (filled[i] !== 0xffffffff) return;
      const pixels = new Uint32Array(paint.data.buffer),
        from = pixels[i];
      const c = colors[active],
        rgb = parseInt(c, 16);
      const to = (0xff000000 | ((rgb & 255) << 16) | (rgb & 0xff00) | (rgb >> 16)) >>> 0;
      if (from === to) return;
      history.push(new ImageData(new Uint8ClampedArray(paint.data), width, height));
      if (history.length > 8) history.shift();
      const todo = [i];
      pixels[i] = to;
      function visit(j) {
        if (pixels[j] === from) {
          pixels[j] = to;
          todo.push(j);
        }
      }
      while (todo.length) {
        const j = todo.pop();
        if (j % width) visit(j - 1);
        if (j % width !== width - 1) visit(j + 1);
        visit(j - width);
        visit(j + width);
      }
      render();
      tone(415, 615, 0.09, 0.034);
    };
  };
})();

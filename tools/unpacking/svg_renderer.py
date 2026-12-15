#!/usr/bin/env python3
"""Shared headless-Chromium SVG -> high-res PNG rasterizer for Glimmie art pipelines.

Uses a single reusable Chromium browser instance via Playwright to rasterize
crisp flat Bluey picture-book SVGs at arbitrary Retina scale (2x for full rooms,
4x for transparent RGBA item cutouts) with zero near-black pixel verification.
"""

from __future__ import annotations

import io
from pathlib import Path
from typing import Iterable, Tuple

from PIL import Image
from playwright.sync_api import sync_playwright

CHROME_PATH = "/usr/bin/google-chrome"


def count_near_black_rgb(img: Image.Image, threshold: int = 32) -> int:
    """Count opaque pixels whose R, G, and B are all below `threshold`."""
    if img.mode == "RGBA":
        data = img.getdata()
        return sum(
            1 for r, g, b, a in data if a >= 24 and r < threshold and g < threshold and b < threshold
        )
    rgb = img.convert("RGB")
    return sum(
        1 for r, g, b in rgb.getdata() if r < threshold and g < threshold and b < threshold
    )


class ChromiumSVGRenderer:
    """Batch-rasterizes SVGs to exact pixel PNGs using one headless Chrome instance."""

    def __init__(self, chrome_path: str = CHROME_PATH):
        self._chrome_path = chrome_path
        self._pw = None
        self._browser = None
        self._page = None
        self._current_vp: Tuple[int, int, float] | None = None

    def __enter__(self) -> "ChromiumSVGRenderer":
        self._pw = sync_playwright().start()
        self._browser = self._pw.chromium.launch(
            executable_path=self._chrome_path,
            args=["--no-sandbox", "--disable-gpu", "--disable-dev-shm-usage"],
        )
        return self

    def __exit__(self, exc_type, exc, tb) -> None:
        if self._page is not None:
            self._page.close()
            self._page = None
        if self._browser is not None:
            self._browser.close()
            self._browser = None
        if self._pw is not None:
            self._pw.stop()
            self._pw = None

    def _ensure_page(self, width: int, height: int, scale: float):
        key = (width, height, scale)
        if self._page is None or self._current_vp != key:
            if self._page is not None:
                self._page.close()
            self._page = self._browser.new_page(
                viewport={"width": width, "height": height},
                device_scale_factor=scale,
            )
            self._current_vp = key

    def render_svg_to_image(
        self,
        svg: str,
        width: int,
        height: int,
        scale: float = 2.0,
        transparent: bool = False,
    ) -> Image.Image:
        self._ensure_page(width, height, scale)
        bg = "transparent" if transparent else "#FDF8EE"
        html = (
            "<!doctype html><html><head><style>"
            f"html,body{{margin:0;padding:0;width:{width}px;height:{height}px;"
            f"overflow:hidden;background:{bg};}}"
            "svg{display:block;shape-rendering:geometricPrecision;}"
            "</style></head><body>"
            f"{svg}"
            "</body></html>"
        )
        self._page.set_content(html, wait_until="load")
        png_bytes = self._page.screenshot(
            omit_background=transparent,
            type="png",
            clip={"x": 0, "y": 0, "width": width, "height": height},
        )
        img = Image.open(io.BytesIO(png_bytes))
        return img.convert("RGBA" if transparent else "RGB")

    def render_svg_to_file(
        self,
        svg: str,
        out_path: Path,
        width: int,
        height: int,
        scale: float = 2.0,
        transparent: bool = False,
    ) -> Image.Image:
        out_path.parent.mkdir(parents=True, exist_ok=True)
        img = self.render_svg_to_image(
            svg, width=width, height=height, scale=scale, transparent=transparent
        )
        img.save(out_path, format="PNG", optimize=True)
        return img

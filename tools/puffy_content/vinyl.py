"""High-res SVG rasterizer (rsvg-convert / PyMuPDF) and IRL puffy vinyl sticker finish."""
import io
import math
import shutil
import subprocess
from PIL import Image, ImageChops, ImageDraw, ImageFilter

try:
    import pymupdf
except ImportError:
    pymupdf = None


def render_svg(svg, w, h, scale=2):
    """Render SVG fragment to RGBA Pillow Image at (w*scale, h*scale)."""
    xml = (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" '
        f'viewBox="0 0 {w} {h}">{svg}</svg>'
    ).encode("utf-8")
    pw, ph = int(round(w * scale)), int(round(h * scale))
    if shutil.which("rsvg-convert"):
        proc = subprocess.run(
            ["rsvg-convert", "-w", str(pw), "-h", str(ph), "-f", "png"],
            input=xml,
            capture_output=True,
            check=True,
        )
        return Image.open(io.BytesIO(proc.stdout)).convert("RGBA")
    if pymupdf is not None:
        with pymupdf.open(stream=xml, filetype="svg") as doc:
            pix = doc[0].get_pixmap(matrix=pymupdf.Matrix(scale, scale), alpha=True)
            return Image.frombytes("RGBa", (pix.width, pix.height), pix.samples).convert("RGBA")
    raise RuntimeError("Neither rsvg-convert nor pymupdf is available for SVG rendering.")


def dilate_alpha(alpha, radius):
    """Circular alpha dilation for smooth, crisp white vinyl die-cut borders."""
    if radius <= 0:
        return alpha.copy()
    w, h = alpha.size
    out = Image.new("L", (w, h), 0)
    steps = max(12, int(round(radius * 3.5)))
    for i in range(steps):
        ang = 2.0 * math.pi * i / steps
        dx = int(round(math.cos(ang) * radius))
        dy = int(round(math.sin(ang) * radius))
        shifted = ImageChops.offset(alpha, dx, dy)
        # Clear wrap-around edges cleanly
        if dx > 0:
            ImageDraw.Draw(shifted).rectangle((0, 0, dx - 1, h), fill=0)
        elif dx < 0:
            ImageDraw.Draw(shifted).rectangle((w + dx, 0, w, h), fill=0)
        if dy > 0:
            ImageDraw.Draw(shifted).rectangle((0, 0, w, dy - 1), fill=0)
        elif dy < 0:
            ImageDraw.Draw(shifted).rectangle((0, h + dy, w, h), fill=0)
        out = ImageChops.lighter(out, shifted)
    out = out.filter(ImageFilter.GaussianBlur(1.2))
    return out.point(lambda p: 255 if p > 64 else int(p * 3.2)).filter(ImageFilter.GaussianBlur(0.55))


def apply_puffy_vinyl(rgba, border_radius=8, lip_dx=2, lip_dy=4, lip_color="#C4B0C8",
                      rim_color="#FFFFFF", sheen_strength=1.0, preserve_inner_holes=False):
    """Give an RGBA artwork a crisp white die-cut rim, 3D foam lip, dome shading & glossy sheen."""
    size = rgba.size
    alpha = rgba.getchannel("A")
    bbox = alpha.getbbox()
    if bbox is None:
        return rgba.copy()
    x0, y0, x1, y1 = bbox
    w, h = x1 - x0, y1 - y0

    # Clamp border radius so we keep >= 6px transparent margin inside the 384x384 canvas
    max_margin = min(x0, y0, size[0] - x1, size[1] - y1)
    safe_radius = max(2, min(border_radius, max_margin - 9))
    if preserve_inner_holes:
        safe_radius = min(safe_radius, 5)

    rim_mask = dilate_alpha(alpha, safe_radius)
    # Zero out outer 5px frame strictly so antialiased blur never touches the safe margin
    rdraw = ImageDraw.Draw(rim_mask)
    rdraw.rectangle((0, 0, size[0] - 1, 5), fill=0)
    rdraw.rectangle((0, size[1] - 6, size[0] - 1, size[1] - 1), fill=0)
    rdraw.rectangle((0, 0, 5, size[1] - 1), fill=0)
    rdraw.rectangle((size[0] - 6, 0, size[0] - 1, size[1] - 1), fill=0)
    rim_bbox = rim_mask.getbbox() or bbox
    _, _, rr, rb = rim_bbox
    safe_dx = min(lip_dx, max(0, size[0] - 7 - rr))
    safe_dy = min(lip_dy, max(0, size[1] - 7 - rb))

    # 1. 3D foam vinyl thickness lip beneath white die-cut
    canvas = Image.new("RGBA", size, (0, 0, 0, 0))
    if safe_dx > 0 or safe_dy > 0:
        lip_alpha = Image.new("L", size, 0)
        lip_alpha.paste(rim_mask, (safe_dx, safe_dy))
        lip_layer = Image.new("RGBA", size, lip_color)
        lip_layer.putalpha(lip_alpha)
        canvas.alpha_composite(lip_layer)

    # 2. Crisp pure white vinyl die-cut backing
    backing = Image.new("RGBA", size, rim_color)
    backing.putalpha(rim_mask)
    canvas.alpha_composite(backing)

    # 3. Crisp artwork ink
    canvas.alpha_composite(rgba)

    # 4. Domed 3D pillow shading (subtle lower-right depth + bright upper-left gloss)
    if sheen_strength > 0 and w > 20 and h > 20:
        # Inner bottom-right pillow shadow clipped to ink
        eroded = alpha.filter(ImageFilter.MinFilter(5))
        inner_offset = Image.new("L", size, 0)
        inner_offset.paste(eroded, (-4, -5))
        shade_mask = ImageChops.subtract(alpha, inner_offset).filter(ImageFilter.GaussianBlur(4.0))
        shade_mask = ImageChops.multiply(shade_mask, alpha)
        shade_mask = shade_mask.point(lambda p: int(p * 0.22 * sheen_strength))
        shade = Image.new("RGBA", size, "#4D2658")
        shade.putalpha(shade_mask)
        canvas.alpha_composite(shade)

        # Broad soft upper vinyl pillow dome highlight
        dome = Image.new("L", size, 0)
        dpen = ImageDraw.Draw(dome)
        dpen.ellipse((x0 + w * 0.08, y0 + h * 0.04, x0 + w * 0.80, y0 + h * 0.42),
                     fill=int(92 * sheen_strength))
        dome = ImageChops.multiply(dome.filter(ImageFilter.GaussianBlur(max(4, min(12, w * 0.06)))), alpha)
        dome_layer = Image.new("RGBA", size, "#FFFDF9")
        dome_layer.putalpha(dome)
        canvas.alpha_composite(dome_layer)

        # Crisp glossy vinyl specular streak + catchlight dot (IRL vinyl sheen!)
        spec = Image.new("L", size, 0)
        spen = ImageDraw.Draw(spec)
        arc_w = max(3, int(round(min(w, h) * 0.026)))
        spen.arc((x0 + w * 0.11, y0 + h * 0.08, x0 + w * 0.88, y0 + h * 0.72),
                 198, 258, fill=int(215 * sheen_strength), width=arc_w)
        spen.arc((x0 + w * 0.16, y0 + h * 0.11, x0 + w * 0.82, y0 + h * 0.68),
                 266, 276, fill=int(235 * sheen_strength), width=arc_w)
        inner_clip = alpha.filter(ImageFilter.MinFilter(5))
        spec = ImageChops.multiply(spec.filter(ImageFilter.GaussianBlur(1.1)), inner_clip)
        spec_layer = Image.new("RGBA", size, "#FFFFFF")
        spec_layer.putalpha(spec)
        canvas.alpha_composite(spec_layer)

    return canvas

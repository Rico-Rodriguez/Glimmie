"""Fit individual staged PetVet tool traces to their existing gameplay tips.

All transforms operate on existing SVG subpaths before the converter computes
the union fit. No geometry from petvet.json, path order or paint is changed.
"""
import math


def _move(sub, degrees, center, target, scale=1):
    """Rigid registration, optionally scaling a whole accessory uniformly."""
    angle = math.radians(degrees)
    c, s = math.cos(angle)*scale, math.sin(angle)*scale
    result = []
    for seg in sub:
        out = [seg[0]]
        for i in range(1, len(seg), 2):
            x, y = seg[i]-center[0], seg[i+1]-center[1]
            out.extend((target[0]+c*x-s*y, target[1]+s*x+c*y))
        result.append(tuple(out))
    return result


def fit_tool(name, shapes):
    """Register functional ends, preserving the final repo bounding boxes."""
    # Fail on a new trace with regrouped paths rather than silently moving
    # another component in place of the spoon, lid or toothpaste.
    groups = {
        "syrup": [1, 1, 2, 2],
        "cream": [2, 1, 1, 1, 1, 1, 1, 1, 1, 2, 1],
        "brush": [1, 2],
        "toothbrush": [1, 2, 1, 1, 1, 1, 1],
    }
    if name not in groups:
        return
    if [len(s["subs"]) for s in shapes] != groups[name]:
        raise ValueError(f"{name}: changed SVG grouping; recheck held tool registration")
    if name == "syrup":
        # Spoon and bowl are each grouped with an unrelated bottle path.
        # Rotate the spoon to face left, as in the original horizontal tool.
        for i, j in ((2, 0), (3, 1)):
            sub = shapes[i]["subs"][j]
            shapes[i]["subs"][j] = _move(sub, -120, (184, 95), (101, 92))
        # Leave a visible gap between the bowl rim and the bottle label.
        shapes[2]["subs"][1] = _move(shapes[2]["subs"][1], 0, (0, 0), (0, 19))
    elif name == "cream":
        # Tip the jar toward the lower-right contact point; the separate lid
        # belongs beside the jar, not under the user's finger.
        for i, shape in enumerate(shapes):
            for j, sub in enumerate(shape["subs"]):
                if i in (6, 8) or (i, j) == (0, 1):
                    shape["subs"][j] = _move(sub, 0, (130, 97), (48, 98), .8)
                else:
                    shape["subs"][j] = _move(sub, 145, (54, 33), (128, 98))
    elif name == "brush":
        # The repo frame is nearly square; fit the oval on the diagonal to
        # keep it from becoming a tall, narrow paddle.
        for shape in shapes:
            shape["subs"] = [_move(sub, 45, (73, 56), (94, 40), .66)
                             for sub in shape["subs"]]
    elif name == "toothbrush":
        # The trace has already been mirrored. Seat both paste layers on
        # the bristles' exposed diagonal rather than floating by the handle.
        for i in (2, 3):
            sub = shapes[i]["subs"][0]
            shapes[i]["subs"][0] = _move(sub, -135, (58, 158), (38, 60), .56)

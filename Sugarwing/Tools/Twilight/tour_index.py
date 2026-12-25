"""Register the isolated cells of tour-cast.png in the shared subject index."""
import cv2 as cv
import numpy as np


def register_cast(subjects, alpha):
    side = alpha.shape[0] // 6
    assert alpha.shape == (side * 6, side * 6)
    for i in range(36):
        x, y = i % 6 * side, i // 6 * side
        tile = alpha[y:y + side, x:x + side]
        # Keep the full tile, including detached highlights. Pick a solid
        # interior texel in local row-major coordinates for the shader probe.
        distance = cv.distanceTransform((tile == 255).astype(np.uint8),
                                        cv.DIST_L2, cv.DIST_MASK_PRECISE)
        assert distance.max() > 1
        subjects[124 + i] = dict(atlas=12, x=x, y=y, side=side, seed=int(distance.argmax()))


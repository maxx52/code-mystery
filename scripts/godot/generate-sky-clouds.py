"""Create a seamless equirectangular cloud alpha map for the Compatibility sky."""

from pathlib import Path

import numpy as np
from PIL import Image


WIDTH, HEIGHT = 512, 256
RNG = np.random.default_rng(20261209)


def main() -> None:
	x_grid, y_grid = np.meshgrid(np.arange(WIDTH), np.arange(HEIGHT))
	alpha = np.zeros((HEIGHT, WIDTH), dtype=np.float32)
	# Rounded overlapping lobes form small cumulus groups; wrap X for a clean horizon seam.
	for cluster_x in np.linspace(12, WIDTH - 12, 12):
		cluster_x += RNG.uniform(-13.0, 13.0)
		cluster_y = RNG.uniform(90.0, 116.0)
		for _ in range(int(RNG.integers(6, 10))):
			center_x = cluster_x + RNG.normal(0.0, 18.0)
			center_y = cluster_y + RNG.normal(0.0, 9.0)
			radius_x = RNG.uniform(11.0, 25.0)
			radius_y = RNG.uniform(8.0, 16.0)
			dx = (x_grid - center_x + WIDTH * 0.5) % WIDTH - WIDTH * 0.5
			dy = y_grid - center_y
			distance = (dx / radius_x) ** 2 + (dy / radius_y) ** 2
			lobe = np.exp(-1.25 * distance ** 1.25) * RNG.uniform(0.34, 0.56)
			alpha = 1.0 - (1.0 - alpha) * (1.0 - lobe)

	# Keep clouds above the distant horizon and fade them softly at both edges.
	v = np.linspace(0.0, 1.0, HEIGHT, endpoint=False)[:, None]
	cloud_band = np.clip((v - 0.31) / 0.06, 0.0, 1.0) * np.clip((0.60 - v) / 0.09, 0.0, 1.0)
	alpha = np.clip(alpha * cloud_band * 0.68, 0.0, 0.68)

	rgba = np.empty((HEIGHT, WIDTH, 4), dtype=np.uint8)
	rgba[:, :, :3] = (255, 236, 220)
	rgba[:, :, 3] = np.round(alpha * 255).astype(np.uint8)
	output = Path(__file__).resolve().parents[2] / "godot" / "assets" / "textures" / "academy_sky_clouds.png"
	output.parent.mkdir(parents=True, exist_ok=True)
	Image.fromarray(rgba, "RGBA").save(output, optimize=True)
	print(f"Wrote {output} ({WIDTH}x{HEIGHT}, seamless equirectangular RGBA)")


if __name__ == "__main__":
	main()

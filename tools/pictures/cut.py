"""Cuts the pictures of README.md out of the drawn screens. Called by make.sh."""
import os
import sys

# picture -> (scene, the part of the 1024 by 768 screen it shows, or None for all of it)
HELPER = (80, 80, 944, 680)
NEATS = (204, 108, 816, 658)
PICTURES = {
    "gui-party": ("screen/party", None),
    "gui-raid": ("screen/raid", None),
    "gui-skills": ("screen/skills", (312, 120, 712, 300)),
    "gui-setup": ("setup/window-parts", (200, 60, 824, 700)),
    "helper-upgrades": ("helper/one", HELPER),
    "helper-supplies": ("helper/buffs", HELPER),
    "helper-auto": ("helper/auto", HELPER),
    "helper-keys": ("helper/keys", HELPER),
    "neats-damage": ("neats/players", NEATS),
    "neats-spells": ("neats/breakdown", NEATS),
    "neats-farm": ("neats/farm-page", NEATS),
    "neats-gather": ("neats/gather-on", NEATS),
}

if sys.argv[1] == "--names":
    print("\n".join(scene + ".html" for scene, _ in PICTURES.values()))
    sys.exit()

from PIL import Image  # noqa: E402

shots, out = sys.argv[1:3]
os.makedirs(out, exist_ok=True)
for name, (scene, part) in PICTURES.items():
    image = Image.open(os.path.join(shots, scene + ".png")).convert("RGB")
    if part:
        k = image.width / 1024
        image = image.crop(tuple(round(v * k) for v in part))
    image.thumbnail((1400, 1400))
    image.save(os.path.join(out, name + ".jpg"), quality=88, optimize=True)

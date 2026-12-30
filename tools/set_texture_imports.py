"""Gives every 3D texture mipmaps and graphics card compression.

Godot only does this by itself inside the editor. Run after `godot --import` has
created the .import files for new textures, then import again.
"""
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / "assets"
changed = 0


def configure(folder, pattern="*", **options):
    global changed
    for path in sorted((ROOT / folder).rglob(pattern + ".import")):
        text = path.read_text(encoding="utf8")
        if 'importer="texture"' not in text:
            continue
        new = text
        for key, value in options.items():
            new = re.sub(rf"^{key.replace('__', '/')}=.*$", f"{key.replace('__', '/')}={value}", new, flags=re.M)
        if new != text:
            path.write_text(new, encoding="utf8", newline="\n")
            changed += 1


packed = dict(compress__mode=2, mipmaps__generate="true", detect_3d__compress_to=0)
for folder in ("textures/bark", "textures/building", "models/nature"):
    configure(folder, "*", **packed)
configure("textures/bark", "*", compress__high_quality="true")
configure("textures/foliage", "*", **packed, compress__high_quality="true",
          mipmaps__preserve_alpha_test_coverage="true", mipmaps__alpha_test_threshold=0.4)
configure("textures/foliage", "*_normal.png", mipmaps__preserve_alpha_test_coverage="false", compress__normal_map=1)
configure("textures/creatures", "*", **packed, compress__high_quality="true")
for name, coverage in (("hair", .36), ("feather", .36), ("frond", .36)):
    configure("textures/creatures", name + ".png", mipmaps__preserve_alpha_test_coverage="true", mipmaps__alpha_test_threshold=coverage)
configure("textures/creatures", "feather_normal.png", compress__normal_map=1)
configure("models/nature", "*_nor_gl_*", compress__normal_map=1)
configure("textures/people", "*", **packed, compress__high_quality="true")
configure("textures/people", "*_normal.jpg", compress__normal_map=1)
for name in ("hair_*", "beard_*", "brow_*", "lashes"):
    configure("textures/people", name + ".png", mipmaps__preserve_alpha_test_coverage="true", mipmaps__alpha_test_threshold=.36)
print(changed, "import files changed")

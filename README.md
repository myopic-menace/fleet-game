# Fleet

A 3D space dogfight made with Godot 4.8. The first mission is an escort flight around a large carrier.

| Folder | What is in it |
| --- | --- |
| `game/` | The Godot project |
| `game/tests/` | Pictures and licence helpers, left out of the exported game |
| `art/src/` | Scripts that build every model, texture and sound. Nothing is drawn by hand |
| `release/` | Installer, Steam artwork, the zip's README |
| `tools/play_through.sh` | A robot pilot flies every stage without a picture |
| `tools/package.sh` | Builds the Linux zip |

**Art:** needs Python 3.13 with `bpy`, `numpy` and `pillow`. Run `python art/src/build_models.py [names]`, `build_textures.py` or `build_audio.py`.

**Useful arguments** (after `--`): `--stage=N` starts at a stage, `--look=deck|high|ultra`, `--level=easy|normal|hard`, `--robot` lets the robot fly.

**Release:** raise the version in `game/project.godot` and `game/main.gd`, add `docs/changelog/<version>.md`, and merge to main. The Release workflow publishes it once per version.

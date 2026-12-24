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

**Art:** needs Python 3.13 with `bpy`, `numpy` and `pillow`. Run `python art/src/build_models.py [names]`, `build_textures.py`, `build_audio.py` or `build_music.py`.

**Words:** nobody speaks out loud. Lines are read, on the radio or on a call, and `Battle.reading_time()` says how long they stay. Up to 0.30 there were recorded voices; the clips and the script that made them are in the git history. Files with SPOILERS in the name hold story lines the owner has not heard yet: never quote them in pull requests, releases or messages.

**Campaign:** `game/campaign.gd` holds the rules, `game/sortie.gd` flies missions written as steps in `game/story-SPOILERS.json`. Try one with `--sortie=NAME` (and `--flags=a,b` for choices made earlier). The steps are explained at the top of `sortie.gd`; `ground.gd` is the canyon and `shaft.gd` the inside of something large. `fleet_map.gd` and `hangar.gd` are the rooms between missions, `call.gd` and `faces.gd` the people. A portrait saved as `game/faces/<name>.webp` replaces a drawn face. Ways to play that only one mission has are in `game/plays/`, one file each, with what a step needs written at the top; `MORE=--clumsy tools/fly_sorties.sh NAMES` makes the robot do them wrong. Pictures of the rooms: `tests/rooms.tscn`. Tests: `tests/campaign.tscn` and `tools/fly_sorties.sh`. The checks on GitHub fly only a fifth of the missions each time, so fly them all before opening a pull request.

**Saves:** `game/saves.gd` keeps up to six side by side. The first lies in `user://` as it always has, the others in `user://save2/` and on. Everything that belongs to a player is read and written through `Saves.file()`; picture and sound settings belong to the machine.

**Buttons:** `game/controls.gd` knows every action's button, on a controller and on the keyboard and mouse, and what a player changed (kept per save). Ask it for a button's name with `Controls.names()`, never write one into a text.

**The cats:** `game/cat.gd`, with models from `art/src/build_cats.py`. **The studio intro** in `game/studio/` is the same in every Myopic Menace game, so don't change it here alone. It is left out of tests and robot flights.

**Before every release:** `tools/check_looks.sh` measures every page and every word in flight on four sizes of screen with small and large words, goes back from every page, tries every setting, and compares numbers shown in two places. GitHub runs it too. Look at real pictures as well (`tests/rooms.tscn -- --words=1.3 --rooms=...`), and open a save from an older version.

**Nothing left behind:** `tests/clean.tscn` leaves every mission halfway and compares the world with how it was before (`--part=1/4` for a quarter of them).

**Pressing anything:** `tests/monkey.tscn -- --seed=3 --presses=4000 --done=40` presses buttons at random on every page and in flight.

**Pictures:** `game/art/` (title, places, patches, medals, nose art) and `game/faces/` (portraits; `-alarmed`, `-focused` and `-relieved` for looks) were painted by ChatGPT and picked by Everett. `game/art.gd` and `game/faces.gd` show them.

**Simulator:** `game/modes.gd` turns a choice into a mission, `simulator.gd` holds its menus, `records.gd` what is saved. The places are in `world.gd` (`PLACES`), with pictures from `tests/places.tscn`. Fly one with `--mode=siege`, `line`, `race:reef`, `run:fight:5`, `skirmish:wasp:many:dusk`, `war:narrows:4` or `daily:2026-12-25`; `tools/fly_modes.sh` lets the robot fly them.

**Notice board:** small paid jobs between the story's missions, without end. `game/board.gd` holds the rules, `game/board-SPOILERS.json` the words. A job flies the same kinds of parts as the simulator (`Modes.leg`), with the ship, crew and frigates of the campaign. Test: `tools/fly_jobs.sh`.

**War:** `game/war.gd` holds the rules of winning back the Reach (no pictures in it, so `tests/war.tscn` can play hundreds of wars), `war_map.gd` draws it on the light table. Large ships are `capital.gd`.

**Extras:** `feats.gd` is the badges and what they bring, `photo.gd` the photo mode, `friend.gd` a second person on the turret, `gun_seat.gd` the carrier's guns (`"gunner": true` on a mission seats the player there), `wander.gd` flying about and the tins (`cards-SPOILERS.json`), `rival.gd` the ladder (`rivals-SPOILERS.json`), `drifter.gd` and `jellies.gd` the animals, `mine.gd` and `flares.gd` the dangers, `well.gd` the Long Fall and its streams. `film.gd` holds the moving pictures at the start and at the end of a chapter, `ring_maker.gd` lets you put down a race of your own, `hare_run.gd` is "Keep up", and `buddy.gd` is what each wingmate can do. Giants are in `gunship.gd`; `great_beam.gd` and `hammer.gd` are the special things that some of them have.

**Useful arguments** (after `--`): `--stage=N` starts at a stage, `--look=deck|high|ultra`, `--level=easy|normal|hard`, `--robot` lets the robot fly, `--sortie=NAME --from=N` starts a mission at step N as after a checkpoint.

**Speed:** `tests/speed.tscn` times the processor through a flight without a picture, and `tests/cost.tscn` counts what the graphics card is given (`--at=20,40c`; add `--gpu-profile` before the scene to see each pass). Copies in a MultiMesh are never simplified with distance, so give them a mesh with few faces: `rock_far.glb` comes from `art/src/build_far_rock.py`. Change the sky's brightness with `World.set_glow()`, because every change to the sky's own material makes its reflections anew.

**Release:** raise the version in `game/project.godot` and `game/main.gd`, add `docs/changelog/<version>.md`, and merge to main. The Release workflow publishes it once per version.

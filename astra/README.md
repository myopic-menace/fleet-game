# Fleet · Lark squadron

[README.md](README.md) indexes this optional art pack. [REVIEW.md](REVIEW.md) contains the gameplay findings and test scope. The branch starts at e96fe489. All files remain outside game/. No campaign, ship or UI code changed.

## Cockpit portraits

Each cell links to its individual 1024 × 1024 WebP. I generated a single four-expression sheet per character to keep identity and lighting consistent. The square panels were trimmed and upscaled from 619 pixels. Treat them as in-game portraits, especially for small radio windows.

| Pilot | Relaxed | Focused | Alarmed | Tired but relieved |
|---|---|---|---|---|
| Captain Adeyemi | [![Captain Adeyemi relaxed](faces/captain-adeyemi.webp)](faces/captain-adeyemi.webp) | [![Captain Adeyemi focused](faces/captain-adeyemi-focused.webp)](faces/captain-adeyemi-focused.webp) | [![Captain Adeyemi alarmed](faces/captain-adeyemi-alarmed.webp)](faces/captain-adeyemi-alarmed.webp) | [![Captain Adeyemi relieved](faces/captain-adeyemi-relieved.webp)](faces/captain-adeyemi-relieved.webp) |
| Ines | [![Ines relaxed](faces/ines.webp)](faces/ines.webp) | [![Ines focused](faces/ines-focused.webp)](faces/ines-focused.webp) | [![Ines alarmed](faces/ines-alarmed.webp)](faces/ines-alarmed.webp) | [![Ines relieved](faces/ines-relieved.webp)](faces/ines-relieved.webp) |
| Tobin | [![Tobin relaxed](faces/tobin.webp)](faces/tobin.webp) | [![Tobin focused](faces/tobin-focused.webp)](faces/tobin-focused.webp) | [![Tobin alarmed](faces/tobin-alarmed.webp)](faces/tobin-alarmed.webp) | [![Tobin relieved](faces/tobin-relieved.webp)](faces/tobin-relieved.webp) |

The unsuffixed names match game/faces.gd:16–18. In an integration branch, put those three in game/faces/ for normal radio and call views. Focused suits a target handoff, alarmed a danger call, relieved a return to the hangar. The current loader only selects the unsuffixed file. A future mood selector should fall back to that file, then to the existing drawn face.

## Squadron insignia

| Primary · 1024 px | Alternate · 512 px |
|---|---|
| [![Lark crossing the ring](patch/lark-crossing.png)](patch/lark-crossing.png) | [![Compact badge](markings/lark.png)](markings/lark.png) |
| Flight suit or hangar panel. Use this version for the wing crossing the ring. | Compact cockpit badge with a heavier gold rim. |

## Nose art

Transparent 512 × 512 PNGs. Each can sit on a small UV-mapped panel above the fuselage paint, ahead of the canopy. Keep the original aspect ratio and test both sides of the hull for reversed orientation. These require a separate decal or material pass.

| Comet · interceptor | Orbit · courier | Watch · time trial |
|---|---|---|
| ![Comet](markings/comet.png) | ![Paper plane](markings/orbit.png) | ![Winged watch](markings/watch.png) |
| Puffin · rescue | Bolt · boost | Koi · formation lead |
| ![Puffin](markings/puffin.png) | ![Bolt](markings/bolt.png) | ![Koi](markings/koi.png) |

## Checks

Godot 4.8 imported all twenty textures in a scratch project. An isolated copy of the existing _picture function loaded all three default names at 1024 square. All portraits passed the square-size check. All eight PNGs had transparent corners. In-flight rendering and mood switching were not tested.

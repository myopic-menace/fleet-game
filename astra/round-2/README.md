# Fleet · Round 2

![The Rings](loading/rings.webp)

42 assets for Fleet at d7c57c2d. The loading art follows game/world.gd. Each ship portrait uses the GLB assigned by game/campaign.gd, with studio lights, new materials and a painted backdrop. The carrier uses carrier.glb. Patch and medal assignments are suggestions for the simulator and briefing screens.

The game is unchanged. These files sit outside its import root. In a future integration, use a full-rect TextureRect with aspect cover for backgrounds, a separate live title and controls, and aspect fit for standalone art. A centered 16:10 crop trims 5% per side from a 16:9 picture. Keep important controls inside that margin.

Widescreen paintings were enlarged from approximately 1672 × 941 to 3840 × 2160. The carrier was rendered at 3840 × 2160 over a scaled background. Hangar portraits were reduced from 2240 × 1260. Award PNGs have transparent margins.

Each link opens the individual asset. Byte counts are the stored files before Godot import.

## Loading

| Image | Pixels | Bytes | Suggested placement |
|---|---:|---:|---|
| [loading/blue-reach.webp](loading/blue-reach.webp) | 3840 × 2160 | 963330 | The Blue Reach • carrier escort briefing |
| [loading/reef.webp](loading/reef.webp) | 3840 × 2160 | 1232136 | The Reef • asteroid navigation |
| [loading/ice-shelf.webp](loading/ice-shelf.webp) | 3840 × 2160 | 1209072 | The Ice Shelf • cold orbit approach |
| [loading/long-dusk.webp](loading/long-dusk.webp) | 3840 × 2160 | 947778 | The Long Dusk • violet twilight transition |
| [loading/quiet-place.webp](loading/quiet-place.webp) | 3840 × 2160 | 857360 | The Quiet Place • exploration |
| [loading/storm-front.webp](loading/storm-front.webp) | 3840 × 2160 | 991782 | The Storm Front • weather patrol |
| [loading/rings.webp](loading/rings.webp) | 3840 × 2160 | 1550484 | The Rings • race course transfer |
| [loading/cloud-sea.webp](loading/cloud-sea.webp) | 3840 × 2160 | 1073788 | The Cloud Sea • station approach |

## Titles

| Image | Pixels | Bytes | Suggested placement |
|---|---:|---:|---|
| [titles/launch.webp](titles/launch.webp) | 3840 × 2160 | 774382 | Flight deck start menu • controls at left |
| [titles/vectors.webp](titles/vectors.webp) | 3840 × 2160 | 744446 | Deep space start menu • buttons in dark left third |
| [titles/visor.webp](titles/visor.webp) | 3840 × 2160 | 623144 | Pilot profile and title • left-aligned wordmark |
| [titles/drydock.webp](titles/drydock.webp) | 3840 × 2160 | 909664 | Hangar start menu • masthead above the horizon at left |

## Patches

| Image | Pixels | Bytes | Suggested placement |
|---|---:|---:|---|
| [patches/tidal.png](patches/tidal.png) | 352 × 352 | 221709 | Water-world patrol |
| [patches/canyon.png](patches/canyon.png) | 352 × 352 | 221858 | Terrain training |
| [patches/glacier.png](patches/glacier.png) | 352 × 352 | 225853 | Ice Shelf navigation |
| [patches/eclipse.png](patches/eclipse.png) | 352 × 352 | 221990 | Long Dusk reconnaissance |
| [patches/signal.png](patches/signal.png) | 352 × 352 | 221548 | Communication relay escort |
| [patches/tempest.png](patches/tempest.png) | 352 × 352 | 220897 | Storm Front patrol |
| [patches/rings.png](patches/rings.png) | 352 × 352 | 220461 | Ring course briefing |
| [patches/haven.png](patches/haven.png) | 352 × 352 | 217207 | Station defense |
| [patches/ascent.png](patches/ascent.png) | 352 × 352 | 225094 | Flight school |
| [patches/north.png](patches/north.png) | 352 × 352 | 216278 | Long-distance navigation |
| [patches/ember.png](patches/ember.png) | 352 × 352 | 216102 | Recovery sortie |
| [patches/formation.png](patches/formation.png) | 352 × 352 | 217996 | Wing training |

## Medals

| Image | Pixels | Bytes | Suggested placement |
|---|---:|---:|---|
| [medals/sun.png](medals/sun.png) | 352 × 352 | 131251 | First successful flight |
| [medals/star.png](medals/star.png) | 352 × 352 | 138854 | Daily patrol record |
| [medals/shield.png](medals/shield.png) | 352 × 352 | 130518 | Escort with no carrier damage |
| [medals/wings.png](medals/wings.png) | 352 × 352 | 140681 | Formation flight award |
| [medals/laurels.png](medals/laurels.png) | 352 × 352 | 149533 | Weekly patrol completion |
| [medals/orbit.png](medals/orbit.png) | 352 × 352 | 138779 | Ring course finish |
| [medals/flare.png](medals/flare.png) | 352 × 352 | 121665 | Last stand record |
| [medals/prism.png](medals/prism.png) | 352 × 352 | 129578 | Precision flying |
| [medals/compass.png](medals/compass.png) | 352 × 352 | 128486 | Exploration log |
| [medals/anchor.png](medals/anchor.png) | 352 × 352 | 142495 | Gunner commendation |
| [medals/torch.png](medals/torch.png) | 352 × 352 | 139865 | Lifeboat recovery |
| [medals/summit.png](medals/summit.png) | 352 × 352 | 140655 | Endurance run completion |

## Ships

| Image | Pixels | Bytes | Suggested placement |
|---|---:|---:|---|
| [ships/lark.webp](ships/lark.webp) | 1920 × 1080 | 240808 | Hangar • all-rounder • fighter.glb |
| [ships/anvil.webp](ships/anvil.webp) | 1920 × 1080 | 324750 | Hangar • heavy fighter • anvil.glb |
| [ships/swift.webp](ships/swift.webp) | 1920 × 1080 | 399846 | Hangar • speed specialist • swift.glb |
| [ships/hush.webp](ships/hush.webp) | 1920 × 1080 | 309182 | Hangar • stealth • hush.glb |
| [ships/heron.webp](ships/heron.webp) | 1920 × 1080 | 344084 | Hangar • support • heron.glb |
| [ships/comet.webp](ships/comet.webp) | 1920 × 1080 | 247004 | Hangar • attack • comet.glb |

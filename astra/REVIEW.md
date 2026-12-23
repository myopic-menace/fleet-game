# Fleet review

Line numbers refer to the branch base e96fe489. I also checked the affected simulator logic at 78f6d668. No production files changed.

## 1. High · First zero-point daily defeat aborts the result screen

**Reproduced in isolated Godot 4.8 code.** See game/main.gd:587–600, game/battle.gd:77 and game/simulator.gd:245–256,273 (newer simulator lines 250–261,278).

Lose a daily patrol before scoring on a date with no entry. The player loss path calls sim.over(false, why). The score starts at zero and the victory bonus is skipped. Zero does not beat get(date, 0), so nothing creates the key. The unconditional lookup at 255 throws before the record save and result menu. The robot takes a different path and misses this.

I ran lines 252–256 against Records.fresh(), date "test" and zero points. Godot reported invalid access to key "test" and returned no rows. The full cockpit transition was not tested.

**Fix** — Initialize a missing date to zero, then compare scores and set the personal-best flag only on improvement. Test a first defeat, a second zero and a zero after a positive score. Days flown should count that date once.

## 2. Medium · Reloading at the upgrade screen loses a reward

**Source trace, not replayed.** See game/simulator.gd:80–88,294–325 (newer lines 82–90,299–330).

Win any nonfinal leg of The Long Way Home. Close the process while the three upgrades are on screen. On relaunch select Go on. The leg and damage were already saved at 312, but the upgrade is only applied and saved by the callback at 316–324. Resume calls fork directly. The player starts the next leg without the earned choice.

**Fix** — Persist the offered IDs with the leg update. Resume any pending choice before routing to fork. Apply the choice and clear the pending field in the same save. Test closing immediately before and after choosing a repair.

## 3. Low · Time display can show sixty seconds after a minute

**Reproduced in Godot 4.8.** See game/simulator.gd:20–21,240–244,262,306. Pass 119.98 to clock or finish a timed battle at that duration. It displays `1:60.0`. The minute is truncated before the seconds round up. This is a display error only.

**Fix** — Round total tenths first, then divide by 600 for the minutes and format the remainder in tenths. Check 59.94, 59.98, 119.94 and 119.98.

## Test scope

Godot 4.8 stable reported CAMPAIGN PASSED for both snapshots in isolated projects with the original campaign script, story data and test. The malformed JSON at tests/campaign.gd:77 is an intentional recovery test. Full 3D flights, controller input and audio were not verified. The initial partial project import lacked runtime assets, so its resource errors are excluded.

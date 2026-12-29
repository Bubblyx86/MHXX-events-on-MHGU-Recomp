# Release validation — 2.0.0-rc.1

Record the platform, exact Recomp build, mod version, hunter body type and result
for each check. Capture a screenshot only when it demonstrates a defect or a
specific fix. Test offline with this mod alone first.

## What has been checked

- The candidate builds and passes 11 ARM tests. File I/O, Forge registration and
  archive deserialization are simulated; these tests do not replace a hunt.
- The optional manager passes 15 checks on copied saves, including legacy removal,
  unrelated-data preservation, idempotency, backups and interrupted-update rollback.
- Proxy checks limit edits to draw flags and index counts in both Long Sword
  trees and in the two Palico body models.
- The Baton import preserves source geometry and rig, maps additive materials
  to GU and adds a looped glow pulse. The shared Nyatfire helmet is translated
  forward/down without moving face vertices or changing rig, weights or physics.
  The Baton glow and Nyatfire helmet fit have been approved in manual Windows testing.
  This approval does not certify the other quest, save-mode or platform checks below.
- Windows MHGURecomp 0.24.2 reached Yukumo with a copied character and this mod
  alone. This is a startup smoke test. No visual fix or completed hunt is certified.

## 1. Long Sword: Starlight Gate / Eternal Gate / Infinity Gate

All three use `weapon/w07/075.arc`. Test each upgrade, even though its model is shared.

1. Open the equipment preview, rotate the model through a complete turn, and zoom
   in on the blade base, guard, handle and scabbard. Compare with the report's gray
   rectangular surfaces. There should be no stray plates or triangles.
2. Equip it in town. Check the sheathed model from the rear and both sides, then
   draw it in a quest. Check idle stance, normal slashes, spirit combo and sheathing.
3. Confirm that the intended blade/scabbard surfaces remain visible, textures are
   correct, and there are no stretched vertices, missing parts or new flickering.
4. Change areas, return from the quest, save the test copy and restart. Recheck it.

Report which upgrade and whether the defect occurs in preview, sheathed or drawn
state. The expected fix is removal of hidden proxy geometry, without changing
weapon stats, the visible model, or textures.

Also cover Flame Katana, Eternal Flame and Universe Flame (shared model186),
including the gray scabbard plates reported on Universe Flame.

## 2. Palico: F Star Hat / Suit and F Magical Hat / Robe

The candidate changes the hidden body proxy in F Star Suit and F Magical Robe.
Their hats and F Star World are comparison items. F Magical Baton now uses its
restored model with animated glow; inspect it sheathed and drawn in a quest.
Watch at least three complete glow cycles for a smooth loop without flickering.
Check Nyatfire Kasa, Kasa+ and Kasa Z from the front and sides, then while moving:
closer fit must not introduce clipping through the face or detach during animation.

1. Inspect both outfits in the Palico equipment preview. Rotate and zoom around
   the waist, back, hem, neck and arm openings. Check the pale/stray area seen in
   the F Star Suit report.
2. Equip each hat/body pair on an active Palico. Watch idle, walking and running.
   Take it on a quest and watch attacks, knockdowns and recovery.
3. If available, use Prowler mode with the same outfit. Check movement, weapon draw
   and a support action. The Palico and Prowler render paths both need coverage.
4. Confirm that the intended coat hem and body remain visible: hiding a legitimate
   surface is a failure, even if the stray geometry disappears.
5. Save/restart the copied profile, then inspect the outfit again.

## 3. Star Knight hunter waist: investigation, not a claimed fix

Test Star Knight Coil and Coat with their complete matching armor sets. The two
series use model 565. No speculative waist edit has been made.

- Inspect the waist/leg seam in preview, standing, running, crouching and dodging.
- Test each waist with matching legs, then with ordinary base-game legs to isolate
  clipping between pieces. Reset armor pigment through the game's own menu and
  compare; restore your preferred pigment afterwards in the test copy.
- Cover both hunter body types before claiming both are fixed. One save/body type
  cannot validate the other. Record exact piece names and the action that triggers it.

## 4. Event quests and rewards

Use a copied save with the 15 legacy permanent records removed to exercise virtual
mode. A 1.x save can otherwise hide a virtual-loader failure by supplying the old records.

1. In the Hub's event lists, check the 15 quests listed in the README across Low,
   High, G and Prowler categories. Check titles, clients, objectives and rank gates.
   Use a sufficiently progressed character; preserve native unlock requirements.
2. Accept and depart on each restored quest. Confirm map, monsters, completion
   conditions and reward screen. For an initial candidate pass, cover at least
   one hunt in each category; a stable release needs all 15 checked.
3. Specifically check **USJ: A Dream of Ice and Fire**: correct title/objectives,
   Gammoth and Glavenus, expected tickets, and Twin Star crafting availability.
4. Check ticket names and restored Smithy recipes. Forge and upgrade one hunter
   item and one Palico item normally using their required materials. Gear injected
   into a test box does not validate crafting recipes or unlocks.
5. Launch an unrelated base-game event quest to check that its loader still works.

## 5. Save behavior and removal

Perform these checks only in the copied profile, with the game closed for each
configuration or file change.

1. Start with a clean catalogue and the mod enabled. Confirm restored quests appear.
2. Set `Enabled = false`, restart, and confirm those temporary quests disappear
   while unrelated events remain. Re-enable it and confirm they return.
3. Unequip restored hunter/Palico gear. Disable the whole mod, restart and confirm
   the save loads and the restored quests disappear. Crafted gear must remain in
   the box; `DUMMY` text without the mod is expected. Re-enable and recheck names.
4. For the legacy profile, confirm that permanent quests remain when temporary mode
   is disabled. The optional manager must recognize/remove them on a copy without
   affecting other quests, characters, progression or equipment.
5. Save/restart after normal quest completion. Check rewards, gear and progression.
   Compare the personal save hashes with the pre-test backup: they must be unchanged.

## 6. Multiplayer and Android

After offline checks, test two clients running the same candidate. Verify the
Glavenus quest's title/objectives on host and guest, departure, completion and rewards.
Different versions are a separate compatibility test, not the primary validation.

Android remains a release blocker for any Android compatibility claim. Obtain the
full reported crash log and identify the fork. Test installation, character load,
resident data, virtual quests, a completed hunt, equipment previews and save/restart
on the specific build claimed as supported. A successful Windows run does not
resolve the older Android fork's `resident.arc` abort.

## Release decision

Source and a clearly labeled test candidate can be published with these open
limitations. Do not label it stable or claim the screenshots/Android crash fixed
until the relevant checks pass. Record failures before adding other plugins back;
then re-enable them in small groups to identify conflicts.

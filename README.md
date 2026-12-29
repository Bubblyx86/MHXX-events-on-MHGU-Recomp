## MHXX Event Restoration

Restores 15 MHXX-exclusive event quests and their associated equipment in
MHGURecomp. **2.0.0-rc.1 uses normal mod-folder installation.**

For platform-specific steps, see [Installation](docs/INSTALLATION.md).
For release validation, see [Testing](docs/TESTING.md).

### Installation

1. Close MHGURecomp.
2. Extract the release ZIP into the folder containing `mhgurecomp.exe`.
3. Check that the files are under `mods/mhxx-usj-restoration/romfs/nativeNX/`.
4. Enable **MHXX Event Restoration** in **F1 > Mods**, save and restart if needed.

No installer, save selection or manual quest injection is required. Existing
1.x mod files use the same folder, so replace those files when extracting.
Remove separately renamed copies to avoid loading two versions. GitHub's
**Source code** ZIP wraps the repository in a folder: copy its `mods` folder
into the game directory instead of copying that wrapper folder.

Requires MHGU Switch **1.4.0** game data (build ID
`FB08F1D20FD1204FE7070672777F869B`) and a MHGURecomp PC build with native
Forge plugin support (required Forge API: 1.5.1). This is a MHGURecomp mod;
Switch/emulator packages are not included.

### Temporary quests, configuration and removal

By default the native quest loader receives a virtual catalogue from the mod.
The plugin does not edit `system`, `system_backup` or the loaded save catalogue.
Other event quests keep their original data and loader.

To turn off virtual quests while keeping equipment resources, edit:

```ini
; mods/mhxx-usj-restoration/romfs/nativeNX/plugins/mhxx_event_restoration/settings.ini
[Quests]
Enabled = false
```

Restart the game after changing the INI. Set it back to `true` to restore them.
To disable the entire mod, use **F1 > Mods**, save and restart, or remove
`mods/mhxx-usj-restoration` while the game is closed. Temporary quests then
disappear. Crafted items and equipment stay in your save; their base-game names
return without the mod, commonly `DUMMY`. Unequip restored equipment first,
as its restored model may not exist in the base game.

**Legacy exception:** quests previously written by the 1.x installer, or
explicitly installed permanently, remain in the save after mod removal.

### Optional permanent quests and legacy cleanup

The separate [Permanent Quest Manager](https://github.com/Bubblyx86/MHXX-events-on-MHGU-Recomp/tree/main/optional/permanent-quest-manager)
can install or remove these 15 quest records and unlock flags permanently.
It is **optional**, Windows-only and must run with MHGURecomp closed.

Extract the separate manager ZIP, run `ManagePermanentQuests.cmd`, select the
save file named `system`, then choose **Install** or **Remove** and confirm.
When using the repository directly, run the CMD in
`optional/permanent-quest-manager/` with all its accompanying files present.

The manager verifies and backs up the original files before replacing them.
It updates `system_backup` too, if present, and preserves unrelated events,
characters, progression and crafted equipment. Duplicate quest IDs, unknown
modifications and insufficient free event slots are refused. Recognized 1.x
records can be removed to migrate to temporary mode. Removing permanent records
does not hide the enabled mod's temporary quests. Equipment resources still
require the mod even when quests are installed permanently.

The in-game plugin panel shows status and instructions. Permanent changes are
handled by this external GUI, not by an in-game button or automatic save hook.

### Text and equipment updates

Quest client names, summaries and remaining untranslated equipment descriptions
have English adaptations. The five Western language resource sets receive
these English replacements. They are original adaptations, not official text.
Original quest parameters, ranks, spawn data, subquests, rewards, crafting costs
and unlock requirements are retained; consult the native requirement panel.

Starlight Gate, Eternal Gate and Infinity Gate share `weapon/w07/075.arc`.
Hidden blade and scabbard proxy surfaces that produced gray geometry are disabled.
The Flame Katana, Eternal Flame and Universe Flame tree receives the same
correction in its shared model. Visible surfaces, textures and rigs are retained.

F Star Suit and F Magical Robe now receive the same treatment for one hidden
body proxy each (`otomo/mod/048/b.arc` and `103/b.arc`). The source MHXX meshes
use the hidden EEDA mode. Only draw flags and draw index counts change in the
converted models. The reported Star Knight hunter waist issue is still open;
this candidate makes no changes to that armor.

F Magical Baton now uses its restored weapon model and textures, with an animated
glow pulse and scrolling effect. Its combat values and crafting recipe are unchanged.
The helmet shared by F Nyatfire Kasa, Kasa+ and Kasa Z is moved slightly forward
and down for a closer fit. The Palico face, rig, weights and physics are preserved.
The missing F Kirimi-Chan armor name and description are also restored.

### Event Quests

#### Low Rank

| Quest | Objective |
| :--- | :--- |
| USJ: Giant Glavenus Showdown | Hunt a giant Glavenus |
| USJ: Dance of Two Kirin | Slay two Kirin |
| Sanrio: Let's Get Lazy | Deliver three Wyvern Eggs |
| Capcom: Burning Spirits | Hunt three Rathalos |

#### High Rank

| Quest | Objective |
| :--- | :--- |
| USJ: A Splendid Dance | Hunt a Mizutsune and a Malfestio |
| USJ: Surging Lightning, Raging Flames | Hunt an Astalos and a Hyper Glavenus |
| USJ: A Dream of Ice and Fire | Hunt a Gammoth and a Glavenus — unlocks Twin Star crafting materials |
| USJ: Trail of the Shining Star | Slay a Valstrax |
| Sanrio: Embraced by Crimson Flames | Hunt a Barioth |
| Sanrio: Save the Fish! | Hunt a Hyper Plesioth |
| Macross Delta: New Valkyries | Hunt a Kecha Wacha, a Rathian, and an Astalos |

#### G Rank

| Quest | Rank | Objective |
| :--- | :---: | :--- |
| Hunter x Hunter: The Final Exam | G★3 | Hunt all large monsters except Seltas |
| USJ: Storm over the Sacred Pinnacle | G★4 | Slay an Amatsu |

#### Prowler

| Quest | Rank | Objective |
| :--- | :---: | :--- |
| Sanrio: Let's Get Lazy, Meow | High Rank | Deliver two Carnivore Eggs |
| USJ: Rampaging Horns | G★4 | Break both of Diablos's horns |

### Restored Equipment

#### Hunter Weapons

Seven weapon upgrade trees are restored:

| Weapon Type | Upgrade Tree |
| :--- | :--- |
| Dual Blades | Twin Star Blades → Eternal Star Blades → Reverie Star Blades |
| Sword & Shield | Star Knight Sword → Eternal Sword → Infinity Sword |
| Long Sword | Starlight Gate → Eternal Gate → Infinity Gate |
| Long Sword | Flame Katana → Eternal Flame → Universe Flame |
| Switch Axe | Red Tomahawk → Crimson Tomahawk → Purgatory Tomahawk |
| Hunting Horn | Tama Frypan → Hot Tama Frypan → Fiery Tama Frypan |
| Charge Blade | Starlight Axe → Grandstar Axe → Grandcross Axe |

#### Hunter Armor

- **USJ:** Promising, Halcyon, Lucid, and Dreamy, including their Arch variants.
- **USJ:** Blue Star, Star Rook, and Star Knight.
- **USJ:** Arcfire, Bonfire, Waka, and Wagaku, including their Ruler and Supreme variants.
- **Sanrio / Gudetama:** Nisetama and Nisetama S.
- **Hunter × Hunter:** Gon.

**32 armor entries in total**, including variants and upgrades.

#### Palico Weapons and Armor

| Series | Weapons | Armor |
| :--- | :--- | :--- |
| Meowstar | F Meowstar Gunbai | F Meowstar Helm / Haori |
| Supreme | F Supreme Gunbai | F Supreme Helm / Haori |
| Star | F Star World | F Star Hat / Suit |
| Magical | F Magical Baton | F Magical Hat / Robe |
| Nyatfire | F Flame Naginata, F Conquest Naginata, F Zenith Naginata | F Nyatfire Kasa / Suit, including + and Z variants |
| Capcom / Spirits | F Spirits Sword | F Spirits Helm / Armor, including S variants |
| Sanrio / KIRIMI | F Kirimi Stick | F Kirimi-Chan |
| Macross Δ | F Nyankyrie Weapon | F Nyankyrie Head / Suit |
| Gudetama | F Q.Bacon Skewer | F Gudetama Ppoi |

The Gudetama equipment also includes its X variants.

### Crafting Requirements

Restored equipment requires the corresponding event tickets and additional crafting materials.

### Known Limitations

- This is **2.0.0-rc.1**. The Baton glow and Nyatfire helmet fit have been
  approved in manual Windows testing. Other platform and release checks remain
  documented in [Testing](docs/TESTING.md).
- The online Glavenus `DUMMY` report has **not** been confirmed fixed. Use the same
  mod version on all participating clients when testing; one client's mod cannot
  supply another client's missing text/model resources.
- Android compatibility is unverified. A user reported a `resident.arc` load abort
  on the older `com.mhgu.recomp` Android fork (v1.2 build 21) with mod 1.1.1.
  No Android fix is claimed. See [installation and Android notes](docs/INSTALLATION.md).
- Restored MHXX textures retain their original Nintendo 3DS resolution.


### Source and validation

The virtual loader source and portable build instructions are in [src](https://github.com/Bubblyx86/MHXX-events-on-MHGU-Recomp/tree/main/src).
The optional manager PowerShell source is included beside its launcher.
See [CHANGELOG.md](CHANGELOG.md) for the changes and [Testing](docs/TESTING.md)
for the remaining release checks.

- 11 ARM tests passed against the compiled NRO and native 1.4 loader availability
  checks, including all 15 quests, disabled mode, permanent quest delegation,
  read-only manager behavior, invalid records/configuration and patch conflicts.
- 15 manager checks passed on isolated save copies, including legacy removal,
  preservation of other data, idempotency, disk backups and rollback after a
  simulated interrupted two-file update. Personal saves were not written.
- ARC rebuild checks preserve non-text quest gameplay resources. Model checks
  cover the hidden proxy edits, restored Baton resources and helmet translation.
- SDK file reads, Forge registration and archive deserialization are simulated
  in ARM tests. These checks do not prove event-board, hunt or online behavior.

Note : If you have any issue, you can contact me on discord : **bubblyak**

### Credits

- Twin Star Switch model: [Aradi147 / MHGUCope](https://github.com/Aradi147/MHGUCope).
- Original asset conversion tools: [Scrimas / MHGU-Definitive-Edition](https://github.com/Scrimas/MHGU-Definitive-Edition), GPL-3.0.
- ARC/NSO tooling: [MHGURecomp](https://github.com/morerokk/MHGURecomp), MIT.
- Plugin interface: [Fexty12573 / Forge](https://github.com/Fexty12573/forge).

# Installation

## Windows and Linux: MHGURecomp

Use your own MHGU Switch 1.4.0 game data. Download the mod's release ZIP from
[Releases](https://github.com/Bubblyx86/MHXX-events-on-MHGU-Recomp/releases),
not GitHub's automatic source archive. A test release is a candidate for testing,
not a claim that every supported feature has been validated.

1. Close MHGURecomp. Back up `system` and `system_backup` from the save folder
   configured in your installation. Keep the backup outside the game folder.
2. Extract the mod ZIP beside the MHGURecomp executable. The result must be:

   ```text
   mods/
     mhxx-usj-restoration/
       manifest.txt
       romfs/
         nativeNX/
           loc/arc/resident.arc
           plugins/mhxx_event_restoration.nro
           plugins/mhxx_event_restoration/settings.ini
           ...
   ```

3. If upgrading from 1.x, replace the files in the existing
   `mods/mhxx-usj-restoration` folder. Remove separately renamed duplicates.
   Do not run the old installer again.
4. Start MHGURecomp. Open **F1 > Mods**, enable **MHXX Event Restoration**, save
   the settings and restart if the menu requests it. On Linux, use the same
   folder layout beside your executable or in your configured MHGU home folder.
5. In Forge's plugin menu, check that the catalogue reports ready. If initialization
   fails, keep `log.txt` and report the exact client and mod versions.

The compiled NRO is included. Players do not need Python, Rust, a compiler, or the
optional quest manager. The mod uses Forge API 1.5.1; recent official Recomp builds
provide the loader. Do not copy an emulator's Forge `exefs` module into Recomp.

The layout follows the [community mod directory's installation convention](https://github.com/Oddity-git/MHGURecomp-mods#installing-mods).
That directory is curated by its maintainers; this package layout does not imply
endorsement, inclusion, or verified compatibility on every platform.

If using GitHub's **Code > Download ZIP**, open the wrapper folder and copy its
`mods` folder into the game directory. Copying the wrapper itself will leave the
mod one level too deep.

## Android: identify the port first

The report for Android v1.2 build 21 uses package name `com.mhgu.recomp`.
That is a different build from the current official
[morerokk Android release](https://github.com/morerokk/MHGURecomp/releases).
Do not compare the two version numbers or assume their plugin loaders match.

For the official port (`io.github.morerokk.mhgurecomp`):

1. Use **Android > Export save** and keep both save files somewhere safe.
2. Obtain the mod release ZIP on the device. Open **Android > Import mod (zip)**,
   select it, and check that the imported mod contains the layout shown above.
   The official importer may offer to correct an extra wrapper folder.
3. Enable the mod in **Mods**, save and restart the app.
4. Test with this mod alone before restoring other mods. Do not import a PC test
   save into your normal Android profile just to check installation.

These are the official port's installation steps, based on its
[documentation](https://github.com/morerokk/MHGURecomp#android).
The restoration candidate has not been tested on an Android device. Its virtual
quest plugin, archive loading and converted models still require device testing.

For Khorne's older Android fork, use that fork's documentation to locate its
`mods` and save folders. Support for its native plugin API has not been established.
If its build cannot load Forge NRO plugins, folder installation alone cannot
provide this candidate's temporary quests. The optional manager is Windows-only;
do not use it as an unverified Android workaround.

## Reported Android crash: still open

With mod 1.1.1, a player on Android 13 / Mali-G57 reported an abort after character
loading when `loc/arc/resident.arc` is present, even with no other mods. Removing
that file avoids the abort but also removes restored equipment/ticket data.
Removing it is useful for diagnosis, not a complete installation or a fix.

Please provide:

- The complete `log.txt` from app startup through the abort, not just its last lines.
- The exact APK source, version/build, package name and mod ZIP/version.
- The device model, Android version, GPU and driver version if shown in the log.
- Whether a fresh install of the mod alone reproduces it with copied save data.
- If possible, a comparison log from the same setup with `resident.arc` absent.

Review logs before sharing and redact personal paths, IP addresses, matchmaking
keys and account details. Keep error codes, resource paths, addresses and the
stack trace intact. The supplied log is retained for diagnosis. Its abort signature does not establish
the cause; a reproducible mod-only comparison is still needed. No Android fix is claimed.

## Saves, upgrades and removal

In default mode, the plugin supplies quests in memory. It does not write quest
records into `system` or `system_backup`. Normal game saves still record rewards,
crafted equipment and progression while the mod is enabled.

Quests previously installed by 1.x remain permanent. To migrate, close the game,
back up the save, and use the separate **Permanent Quest Manager > Remove** on a
copy first. It removes recognized records and their download flags while retaining
unrelated events and equipment. An unknown record is refused rather than deleted.
After removal, the enabled plugin supplies those quests temporarily.

To disable temporary quests only, set `[Quests] Enabled = false` in
`romfs/nativeNX/plugins/mhxx_event_restoration/settings.ini`, then restart.
Permanent records remain available until explicitly removed with the manager.

Before removing the whole mod, unequip restored hunter and Palico equipment.
Disable it in **Mods**, save and restart. Crafted gear remains in your save, but
the original game may label it `DUMMY` and cannot provide its restored appearance.
Re-enable the same mod version to restore those resources. Do not delete gear or
replace a personal save as an installation troubleshooting step.

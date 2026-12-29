# Virtual quest catalogue source

`plugin.c` is a freestanding ARM Forge plugin for MHGU Switch 1.4.0, build ID
`FB08F1D20FD1204FE7070672777F869B`. It requires Forge API 1.5.1 or later.
The host resolves its Forge, ImGui and read-only Nintendo filesystem imports.

Build with Python 3 and Clang with ARM support and LLD:

```sh
python tools/build_plugin.py
# If Clang is not on PATH:
python tools/build_plugin.py --clang /path/to/clang
```

The result is `build/mhxx_event_restoration.nro`. Add `--install` to update
the NRO in this repository's mod folder. No game installation, game launch,
save file, network connection or proprietary SDK is needed for this rebuild.
The compiler must support `--target=armv7a-none-eabi` and `-fuse-ld=lld`.

`catalogue.h` contains the 15 quest IDs, catalogue indices and record CRC32s.
The last two columns identify legacy records; the virtual-only plugin does
not use them. The builder checks every current record against its CRC.
`fingerprints.h` guards the specific MHGU 1.4 native loader instructions.
Changing quests or porting to another game executable requires updating these
headers deliberately. The existing text/model ARC files are prebuilt assets;
this command rebuilds the plugin, not the asset conversion pipeline.

The hook passes the native archive loader a stack-local copy of its manager,
with immutable mod records and 15 unlock flags. It leaves the live manager
unchanged. Unrelated quests and disabled virtual mode delegate to the native
loader. Unsupported executable fingerprints and damaged records stop setup.
The plugin has no save-write or permanent-install hook.

The separate optional manager source is in `optional/permanent-quest-manager`.
Do not confuse its explicit save changes with the default virtual mode.

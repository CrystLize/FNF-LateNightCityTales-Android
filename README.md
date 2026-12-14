# Late Night City Tales — Android Port

An Android (ARM64) port of the Friday Night Funkin' mod **Late Night City Tales**
by FrazeRIP, built on Psych Engine 0.5.2h Modified (mobile) by MaysLastPlay.
First public release: **1.0.0** (versionCode 10000).

- Package: `com.frazerip.latenightcitytales`
- Android 11+ tested (minSdk 21, targetSdk 33), ARM64 (`arm64-v8a`) only
- App-internal storage only — no external storage permission needed
- 1280x720 internal rendering (16:9 letterbox), English assets at original size
- Touch controls: hitbox and virtual D-Pad (customizable), back button = Esc
- Chapter 1 + hidden week (Lonely Sapphire) + tutorial remix
- Separate options: Disable Note Glow / Disable Shaders / Disable Particles

## Credits

- **CrystalDev & Yuza** — Mod Porter (this Android port)
- **MaysLastPlay** — Psych Engine Porter (mobile 0.5.2h Modified base)
- **FrazeRIP** — original Late Night City Tales mod
- **Shadow Mario / Psych Engine team** — Psych Engine
- **Friday Night Funkin'** — ninjamuffin99, PhantomArcade, evilsk8r, Kawai Sprite

See `CREDITS.md` for full attribution and `LICENSE` for the code license.

## Building from source

Toolchain used for the 1.0.0 release:

- Haxe **4.2.5** (4.3.x fails on this Flixel version's macros)
- JDK 17, Android SDK platform 33 / build-tools 33.0.2, NDK 25.1.8937393
- Gradle 7.5.1 / Android Gradle Plugin 7.3.1 (set in `Project.xml`)
- Haxelib: lime 8.0.2, openfl 9.2.2, flixel 5.5.0, flixel-addons 3.0.2,
  flixel-ui 2.6.1, hxcpp 4.2.1, hscript 2.5.0, format 3.5.0, actuate 1.9.0,
  tjson 1.4.0, hxp 1.2.0
- `haxelib git linc_luajit https://github.com/superpowers04/linc_luajit`
- `haxelib git extension-androidtools https://github.com/MaysLastPlay77/extension-androidtools`

Build:

```bash
haxelib run lime build android --template=templates
```

The `--template=templates` flag is required: the custom Android template
(MainActivity + manifest) in `templates/` is not picked up from `Project.xml`
on Lime 8.0.2.

Notes:

- Chapter 1 is packaged as `assets/lnct/lnct_mods.zip` and extracted once on
  first launch into the app's internal storage.
- The release APK is signed with the porter's local keystore; your own build
  will use your own signing config (not included in this source).
- `README-PSYCH-ENGINE.md` is the original Psych Engine README.

## License

This port's code follows the original projects' license, Apache License 2.0
(see `LICENSE`). Mod assets (art, music, charts, videos) belong to the
original mod creators and are included for this port; see `CREDITS.md`.

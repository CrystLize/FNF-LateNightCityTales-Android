# Late Night City Tales — Android Port

Port Android (ARM64) dari mod Friday Night Funkin' **Late Night City Tales**
oleh FrazeRIP, dibangun di atas Psych Engine 0.5.2h Modified (mobile) oleh
MaysLastPlay. Versi rilis publik pertama: **1.0.0** (versionCode 10000).

- Package: `com.frazerip.latenightcitytales`
- Android 11+ (minSdk 21, targetSdk 33), ARM64 (`arm64-v8a`) saja
- Penyimpanan internal aplikasi saja — tidak butuh izin storage eksternal
- Render internal 1280×720 (16:9 letterbox), assets English ukuran asli
- Kontrol sentuh: hitbox dan virtual D-Pad (bisa dikustomisasi), back = Esc
- Chapter 1 + hidden week (Lonely Sapphire) + tutorial remix
- Opsi terpisah: Disable Note Glow / Disable Shaders / Disable Particles

## Credits

- **CrystalDev & Yuza** — Mod Porter (port Android ini)
- **MaysLastPlay** — Psych Engine Porter (base mobile 0.5.2h Modified)
- **FrazeRIP** — mod Late Night City Tales asli
- **Shadow Mario / Psych Engine team** — Psych Engine
- **Friday Night Funkin'** — ninjamuffin99, PhantomArcade, evilsk8r, Kawai Sprite

Lihat `CREDITS.md` untuk atribusi lengkap dan `LICENSE` untuk lisensi kode.

## Build dari source

Toolchain yang dipakai untuk rilis 1.0.0:

- Haxe **4.2.5** (4.3.x gagal di macro Flixel versi ini)
- JDK 17, Android SDK platform 33 / build-tools 33.0.2, NDK 25.1.8937393
- Gradle 7.5.1 / Android Gradle Plugin 7.3.1 (diatur di `Project.xml`)
- Haxelib: lime 8.0.2, openfl 9.2.2, flixel 5.5.0, flixel-addons 3.0.2,
  flixel-ui 2.6.1, hxcpp 4.2.1, hscript 2.5.0, format 3.5.0, actuate 1.9.0,
  tjson 1.4.0, hxp 1.2.0
- `haxelib git linc_luajit https://github.com/superpowers04/linc_luajit`
- `haxelib git extension-androidtools https://github.com/MaysLastPlay77/extension-androidtools`

Build:

```bash
haxelib run lime build android --template=templates
```

Flag `--template=templates` wajib: template Android kustom (MainActivity +
manifest) di folder `templates/` tidak terbaca dari `Project.xml` di Lime 8.0.2.

Catatan:

- Chapter 1 dikemas sebagai `assets/lnct/lnct_mods.zip` dan diekstrak sekali
  saat pertama jalan ke penyimpanan internal aplikasi.
- APK rilis ditandatangani dengan keystore lokal porter; build sendiri akan
  memakai signing config kamu sendiri (tidak disertakan di source ini).
- `README-PSYCH-ENGINE.md` adalah README Psych Engine asli.

## Lisensi

Kode port ini mengikuti lisensi proyek asalnya, Apache License 2.0
(lihat `LICENSE`). Assets mod (gambar, musik, chart, video) adalah milik
pembuat mod aslinya dan disertakan untuk keperluan port ini; lihat
`CREDITS.md`.

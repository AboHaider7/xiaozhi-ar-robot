# xiaozhi robot face — Arabic voice firmware for the Waveshare 1.54" board

Personal firmware for the Waveshare **ESP32-S3-Touch-LCD-1.54** (with battery), built on
[XiaoZhi](https://github.com/78/xiaozhi-esp32) 2.6.1, with the animated **EmoteDisplay** face
instead of the static emoji picture, Arabic (Saudi) language pack, and no wake word
(tap the PWR button to talk).

This repo is **not a fork**. It holds only our changes as a small overlay, and the upstream
source is fetched at a pinned commit when you build. That way a new XiaoZhi release can be
picked up by changing one line in `upstream.lock.json`, and our work never drifts from it.

## What the overlay changes

| File | Change |
| --- | --- |
| `main/boards/waveshare/esp32-s3-touch-lcd-1.54/config.json` | turns on the emote display style, the emote asset pack, 32-char asset names, and sets the emote background to `0xFFFFFF` (this panel runs inverted, so that reads as black) |
| `main/boards/waveshare/esp32-s3-touch-lcd-1.54/esp32-s3-touch-lcd-1.54.cc` | creates `emote::EmoteDisplay` instead of `SpiLcdDisplay`; turns the panel on with `esp_lcd_panel_disp_on_off` (the LVGL class used to do that); clears the panel once; skips the LVGL touch registration, which cannot work without an LVGL display |
| `main/Kconfig.projbuild` | adds this board to the boards allowed to select the emote display style (without it the setting is silently dropped) |
| `main/CMakeLists.txt` | stages the 240x240 emote pack and tells the emote asset builder to use it |
| `main/assets.cc` | asks for the neutral face right after the pack is mounted, so the robot has a face even while it is still provisioning |
| `main/emote_assets/240_240/` | new: the 240x240 emote pack (layout, emote table, font choice). The stock packs only ship 320x240, 360x360 and 1024x600 |

The pack lives outside `main/boards/` because `scripts/build.py` treats every `config.json`
under `main/boards` as a board definition.

## Build

### GitHub Actions (no local toolchain)

Actions → **build-firmware** → *Run workflow*. It fetches ESP-IDF at the pinned commit,
installs the esp32s3 toolchain, applies the overlay, builds, merges the image and uploads:

- `xiaozhi-full.bin` — everything, flash at `0x0`
- `xiaozhi-app.bin` — app only, flash at `0x20000` (keeps the assets already on the device)
- `SHA256SUMS.txt`

### Locally, with ESP-IDF installed

```bash
export IDF_PATH=/path/to/esp-idf        # release/v6.1 or newer, 5.x is not supported
./scripts/build-local.sh                # WORK=/tmp/xz-work by default
```

Output lands in `dist/`.

## Flash

```bash
pip install esptool
# whole image
python -m esptool --chip esp32s3 -p COM10 -b 460800 write-flash 0x0 xiaozhi-full.bin
# app only (face assets already on the device)
python -m esptool --chip esp32s3 -p COM10 -b 460800 write-flash 0x20000 xiaozhi-app.bin
```

## Updating to a new XiaoZhi release

1. Put the new commit hash and version in `upstream.lock.json`.
2. Run the build. If upstream touched a file the overlay patches, `git apply` fails loudly
   instead of producing a wrong image; fix the patch then.

## Notes and limits

- **OTA:** the firmware still points at XiaoZhi's official OTA endpoint, so an official
  update can replace this build. Change `CONFIG_OTA_URL` if the custom face must survive.
- **Touch:** the touch panel is not used in emote mode (the LVGL input device needs an LVGL
  display, which the emote renderer does not create). Talking is the PWR button.
- **On-screen Arabic:** the emote pack's font is Puhui, which has no Arabic glyphs, and the
  emote renderer does no Arabic shaping. The face is unaffected; the voice path is untouched.
- **Wake word:** built with `--wake-word disabled`, matching the tap-to-talk setup.

## Licence

The upstream project is MIT (see `LICENSE-upstream-MIT.txt`). This repo contains only
patches and new asset files, distributed under the same MIT terms. Managed components pulled
in at build time keep their own licences (Espressif components are Apache-2.0; LVGL is MIT).

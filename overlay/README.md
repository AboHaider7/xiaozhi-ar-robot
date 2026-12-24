# Overlay

Two patches, applied in order onto the pinned upstream commit by `scripts/build-local.sh`
and by the GitHub Actions workflow. `git apply` fails if upstream moved under them, which is
the point: a broken patch is a loud failure, not a silently wrong image.

## 0001-emote-face-display.patch

Switches the board from the static `SpiLcdDisplay` to the animated `emote::EmoteDisplay`,
and fixes the three things the switch needs:

- `main/Kconfig.projbuild`: `BOARD_TYPE_WAVESHARE_ESP32_S3_TOUCH_LCD_1_54` added to the
  `USE_EMOTE_MESSAGE_STYLE` dependency list. Without it Kconfig drops the setting and you
  silently get the old display back.
- `main/boards/waveshare/esp32-s3-touch-lcd-1.54/config.json`: emote style, emote asset pack,
  32-char asset names, emote background `0xFFFFFF` (the panel is inverted, so this is black
  on glass).
- `.../esp32-s3-touch-lcd-1.54.cc`: `Display*` instead of `LcdDisplay*`; `EmoteDisplay` in the
  emote branch; `esp_lcd_panel_disp_on_off(panel, true)` (the LVGL class used to turn the
  panel on from its constructor); one full-panel clear, because the emote renderer only
  repaints dirty regions; touch registration skipped, since `lvgl_port_add_touch` asserts on
  a NULL default display and emote mode never initialises LVGL.
- `main/CMakeLists.txt`: 240x240 pack staging and `EMOTE_RESOLUTION`.
- `main/assets.cc`: `SetEmotion("neutral")` right after the pack is mounted, so the face
  exists during provisioning instead of depending on one boot-time call.

## 0002-emote-assets-240x240.patch

Adds `main/emote_assets/240_240/`: `layout.json` (the ten objects the emote layer requires,
placed for a 240x240 panel), `emote.json` (the stock 20-emotion table) and `config.json`
(Puhui 16 pt font, `emoji_large`). The stock emote packs only ship 320_240, 360_360 and
1024_600, so this board needs its own. Eye animations come from `esp_emote_assets/emoji_large`
at build time (125x160 frames).

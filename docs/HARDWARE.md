# Hardware notes

## How the app finds hardware (any device)

| Part | Detection | Used for |
|---|---|---|
| Screen | First connected `/sys/class/drm/card*-*/modes` | Scale = short side / 411 |
| Battery | `power_supply` with `type=Battery` (not `scope=Device`) | %, status, temperature |
| Charger | `power_supply` with `type=USB` or `Mains` | Plugged in or not |
| Charge limit | `charge_control_end_threshold` → `charge_behaviour` → profile | 30–80 % range |
| Backlight | First `/sys/class/backlight/*` | Brightness, night dimming |
| LED | `/sys/class/leds/*`, preferring `indicator`, `status`, `white`; skips `mmc`, `kbd`, `flash` | Blinks while ringing |
| Vibration | evdev device whose `capabilities/ff` has `FF_RUMBLE` | Buzz while ringing |
| Speaker | `alsaucm … get PlaybackPCM/Speaker` (prefix `_ucmXXXX.` removed), else `default` | Alarm sound |
| Time | `/sys/class/rtc/rtc0/since_epoch` + saved offset; `hwclock -w` when settable | Keeps time offline |
| Keys | Power (`KEY_POWER`), volume up/down | Power menu, snooze |

The alarm volume is applied **in software**: the app streams PCM samples into
`aplay` and scales them. That way the fade-in works the same on every device,
without knowing mixer names.

The log line `device: …` (in `journalctl -u phone-clock`) shows what was found.

## Xiaomi Mi A1 (tissot)

postmarketOS `qcom-msm8953` generic port, kernel 7.1, Mesa freedreno (Adreno 506).

| Part | Status | Detail |
|---|---|---|
| Display + GPU | ✅ | 1080×1920 DSI, OpenGL ES 3.1. The GPU firmware loads on first use. |
| Touch | ✅ | `generic ft5x06` |
| Battery | ✅ | `qcom-battery` |
| Charge limit | ✅ via profile | `qcom-smbchg-usb/input_current_limit` = 0 pauses charging. Reading it back still shows the old value, so the app tracks the state itself. |
| Loudspeaker | ✅ via profile | MAX98927 on `plughw:0,2`; needs `Speaker Volume=6`, `Digital Volume` raised |
| Earpiece / headphones | ✅ | `plughw:0,0` (not used) |
| Vibration | ✅ | `spmi_haptics` |
| LED | ✅ | `white:indicator` |
| RTC | ⚠️ read-only | PM8953 RTC can't be set (`hwclock -w` fails); offset method used |
| Wi-Fi | ✅ | `wcn36xx` |

Boot notes for this phone: the stock bootloader loads lk2nd from `boot_a`/`boot_b`,
which boots Linux from `userdata`. The A/B retry counter is reset by `qbootctl`.
See [INSTALL.md](INSTALL.md).

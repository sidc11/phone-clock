# Phone Clock

Turn an old phone into a **bedside clock with alarms**, with large text that's easy to read.
It runs on [postmarketOS](https://postmarketos.org) (Linux for phones) as the only app
on the device. There's no Android and no account, and it needs no internet.

| Home | Screen saver | Alarms | Alarm options | Set time | Ringing |
|---|---|---|---|---|---|
| ![Clock](docs/screenshots/clock.png) | ![Screen saver](docs/screenshots/saver.png) | ![Alarms](docs/screenshots/alarm.png) | ![Alarm options](docs/screenshots/alarm-expanded.png) | ![Time picker](docs/screenshots/picker.png) | ![Ringing](docs/screenshots/ring.png) |

| Settings | Power | Light theme | Analog |
|---|---|---|---|
| ![Settings](docs/screenshots/settings.png) | ![Power](docs/screenshots/power.png) | ![Light](docs/screenshots/clock-light.png) | ![Analog](docs/screenshots/clock-analog.png) |

## Features

- **Big, clear clock:** the time fills the screen, with the weekday and date underneath
- **Made for older users:** large text (with a *Very large* option), big buttons with
  words on them, and only two tabs: **Clock** and **Alarm**
- **Calm screen saver:** after a minute it shows just the time and date on black,
  dimmed at night
- **Alarms:** repeat on chosen days, label, sound, vibrate, Android-style dial time picker
- **Ringing:** large **Snooze** and **Stop** buttons, and any hardware button snoozes.
  The volume rises gradually, the LED blinks and the phone vibrates.
- **5 built-in tones**, synthesized in code, so there are no sound files to license
- **Charge limit:** keeps a battery that's always plugged in between 30 % and 80 %
- **Works offline:** keeps the time across reboots and lets you set it on screen;
  Wi-Fi time sync is optional
- 12/24-hour, dark/light/auto theme, 5 accent colours, digital or analog clock
- Smooth and light on power: GPU rendering, about 1 % CPU when idle

## Supported devices

Any device that runs **postmarketOS** with a working display and touchscreen.
The app finds the hardware through standard Linux interfaces:

| Feature | How it's found |
|---|---|
| Screen size | DRM mode; everything is sized like an Android phone (~411 dp wide) |
| Battery, charging | `/sys/class/power_supply` |
| Charge limit | `charge_control_*_threshold`, `charge_behaviour`, or a tested device-specific method |
| Backlight, LED | `/sys/class/backlight`, `/sys/class/leds` |
| Vibration | Any input device with force-feedback rumble |
| Loudspeaker | ALSA UCM (`HiFi` / `Speaker`), else the default ALSA device |
| Buttons | Power and volume keys |

If a phone needs something extra, a small **device profile** fills it in
(see [devices/](devices/README.md)).

| Tested on | Profile | Notes |
|---|---|---|
| Xiaomi Mi A1 (`tissot`) | [xiaomi-tissot.conf](devices/xiaomi-tissot.conf) | Everything works |

Tried it on another phone? Please add it to this table.

## Install

1. Install postmarketOS on the phone with the **console** user interface. See the
   [postmarketOS wiki](https://wiki.postmarketos.org) for your device, or
   [docs/INSTALL.md](docs/INSTALL.md) for the full Xiaomi Mi A1 walkthrough.
2. Connect it to your PC over USB, then run:

```bash
git clone https://github.com/sidc11/phone-clock.git
cd phone-clock
tools/wifi.sh "Your WiFi name"   # first time only: the phone downloads Qt
tools/deploy.sh                  # builds on the phone and starts the clock
```

The clock then starts by itself on every boot.

**Using it:** see the [User guide](docs/USER_GUIDE.md).

## Development

```
src/       C++: settings, alarms, ringer, audio, hardware, device detection
qml/       QML: the whole interface (Material 3 style)
devices/   optional per-device profiles
system/    install script, systemd unit, OpenRC script, logind config
tools/     deploy.sh, wifi.sh, screenshot.sh, run-desktop.sh
docs/      user guide, install walkthrough, hardware notes
```

On your PC (Qt 6.5+, CMake, Ninja, Roboto font):

```bash
tools/run-desktop.sh                      # run in a window (hardware calls do nothing)
tools/run-desktop.sh --screenshots shots  # render every screen to PNG
tools/deploy.sh                           # build and run on the phone over USB
tools/screenshot.sh                       # screenshot of the real phone screen
ssh user@172.16.42.1 journalctl -u phone-clock -f   # logs
```

## Troubleshooting

| Problem | Fix |
|---|---|
| No alarm sound | Settings → Test alarm. Check the log for `audio output`, and see [devices/](devices/README.md). |
| Text too small or too big | Settings → Text size |
| Wrong time after a reboot | Settings → Date / Time, or turn on Wi-Fi |
| *Charge limit not supported* | The battery driver offers no way to stop charging. A device profile may help. |
| Black screen | `journalctl -u phone-clock -b` on the phone |

## License

[MIT](LICENSE)

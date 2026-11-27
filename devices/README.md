# Device profiles

Phone Clock finds the hardware by itself: battery, charger, backlight, LED,
vibration motor and the loudspeaker (through ALSA UCM). A profile is only
needed when a phone requires something extra.

`system/install.sh` reads `/proc/device-tree/compatible` and installs the
first matching profile as `/etc/phone-clock/device.conf`. The file name is the
compatible string with `,` replaced by `-` (`xiaomi,tissot` → `xiaomi-tissot.conf`).

## Keys

```ini
[display]
scale=2.625            # Qt scale factor. Default: short screen side / 411

[audio]
pcm=plughw:0,2         # ALSA device for aplay. Default: ask UCM, else "default"
ucm_card=hw:0          # UCM card, verb and device used to route to the speaker
ucm_verb=HiFi
ucm_device=Speaker
mixer_card=0           # amixer controls set before ringing
mixer_controls="Speaker Volume=6;Digital Volume=110"

[charging]
# threshold           charge_control_{start,end}_threshold (kernel keeps the range)
# behaviour           charge_behaviour = inhibit-charge / auto
# input_current_limit charger input_current_limit = 0 / old value (only if tested!)
# none                no charge limit
method=behaviour       # Default: threshold, then behaviour, else none
```

## Adding a phone

1. Run the app and read the log: `journalctl -u phone-clock -b | grep device:`.
   It lists what was found.
2. Settings → Test alarm. If it is silent, find the speaker device:
   `alsaucm -c hw:0 list _verbs`, `aplay -l`, `amixer -c0 controls`.
3. Put what was needed in `devices/<vendor>-<codename>.conf` and open a pull request.

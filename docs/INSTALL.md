# Installing from scratch: Xiaomi Mi A1 example

On other phones, install postmarketOS as its [wiki page](https://wiki.postmarketos.org/wiki/Devices)
describes (pick the **console** UI), then continue at step 4.

These are the steps that worked on a Mi A1 (codename `tissot`, model MDG2)
in November 2026. **This erases everything on the phone.**

You need a Linux PC (Arch here) and a USB cable.

```bash
sudo pacman -S android-tools pmbootstrap
```

## 1. Unlock the bootloader

Turn the phone off, then hold **Power + Volume Down** until the fastboot screen appears. Connect USB.

```bash
fastboot devices                 # phone serial should be listed
fastboot oem device-info         # "Device unlocked: false"
fastboot flashing unlock         # confirm on the phone (Vol keys + Power)
```

- `fastboot oem unlock` made this phone hang. `fastboot flashing unlock` worked even
  without enabling "OEM unlocking" in Android.
- The phone wipes itself and boots Android. To get back to fastboot: unplug USB, power
  off, hold **Vol Down**, then **Power**.
- Check: `fastboot getvar unlocked` → `yes`.

## 2. Build postmarketOS

The old Mi A1 port (`xiaomi-tissot`) is archived. Use the **generic msm8953** port,
which includes the Mi A1 drivers and firmware:

```bash
pmbootstrap init
```

| Question | Answer |
|---|---|
| Channel | `edge` |
| Vendor | `qcom` |
| Device codename | `msm8953` |
| Username | `user` |
| Provider questions | Enter (defaults) |
| User interface | `console` |
| Extra packages | Enter (none needed) |

**Type each answer before pressing Enter.** An empty Enter accepts the default shown in brackets.

```bash
pmbootstrap config ssh_keys True   # copy your PC's SSH key into the image
pmbootstrap install                # sets the phone user's password
```

## 3. Flash

The phone must be in fastboot mode. The Mi A1 has two boot slots (A/B), so lk2nd
(a small helper bootloader) goes to both:

```bash
B=~/.local/var/pmbootstrap/chroot_rootfs_qcom-msm8953/boot
fastboot flash boot_a $B/lk2nd.img
fastboot flash boot_b $B/lk2nd.img
fastboot reboot          # lands in lk2nd's own fastboot (shows a menu)

fastboot getvar product  # → lk2nd-msm8953
fastboot flash userdata ~/.local/var/pmbootstrap/chroot_native/home/pmos/rootfs/qcom-msm8953.img
fastboot --set-active=a
fastboot reboot
```

> **Boot slot note:** the stock bootloader allows 7 boot attempts per slot before
> it marks the slot "unbootable" and drops back to fastboot (`product: tissot`).
> If that happens, run `fastboot --set-active=a` and then `fastboot reboot`. Once Linux is up,
> `sudo qbootctl` should show the current slot as `Successful: 1`.

## 4. First login

After about 30 s the phone shows up as a USB network device:

```bash
ssh user@172.16.42.1
```

Allow `sudo` without a password. The clock tools need it, and only your SSH key can log in anyway:

```bash
ssh -t user@172.16.42.1 "sudo sh -c 'echo \"user ALL=(ALL) NOPASSWD: ALL\" > /etc/sudoers.d/10-user && chmod 440 /etc/sudoers.d/10-user'"
```

## 5. Internet and the app

The phone needs internet once, to download Qt and build the app (a few minutes):

```bash
tools/wifi.sh "Your WiFi name"   # asks for the Wi-Fi password
tools/deploy.sh                  # builds on the phone, installs and starts the clock
```

The clock appears on the screen and starts again on every boot.

## Undo / go back to Android

Download the official Mi A1 **fastboot ROM** (Android 9) and flash it with MiFlash or its
`flash_all.sh` script, while the phone is in the stock fastboot mode.

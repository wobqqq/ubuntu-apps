# Drivers

Hardware drivers for the **Acer Predator Triton 300 SE (PT316-51s)** — a laptop
with **hybrid Intel + NVIDIA graphics** — plus the Acer Predator vendor control
features (fans, thermal profiles, RGB keyboard).

| File | Purpose |
|---|---|
| [`install-nvidia.sh`](install-nvidia.sh) | Installs the recommended proprietary NVIDIA driver (`ubuntu-drivers`) |
| [`nvidia-cheatsheet.md`](nvidia-cheatsheet.md) | Monitoring, PRIME offload and troubleshooting commands |
| [`install-predator-sense.sh`](install-predator-sense.sh) | Installs [predator-sense](https://github.com/wobqqq/predator-sense): fans, thermal profiles, Turbo button, RGB keyboard, battery limit |
| [`fix-bluetooth.sh`](fix-bluetooth.sh) | Stops Bluetooth mouse/keyboard lag and dropouts (Intel AX211 power saving) |
| [External USB adapter](#4-external-usb-bluetooth-adapter-built-in-ax211-off) | Switches the built-in AX211 Bluetooth off for a USB adapter (no script, two commands) |

## 1. NVIDIA driver

Installs the driver `ubuntu-drivers` recommends for the GPU (with Canonical's
prebuilt, signed kernel modules), makes sure the open-source `nouveau` driver is
blacklisted, and rebuilds the initramfs. Run with **sudo**; safe to re-run:

```bash
sudo ./install-nvidia.sh
```

A **reboot is required** afterwards. Then verify:

```bash
nvidia-smi              # should list the GPU
lsmod | grep nouveau    # should be empty
```

On a hybrid laptop the Intel GPU drives the display and the NVIDIA GPU stays
asleep until you ask for it (PRIME offload):

```bash
__NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia <command>
```

See [`nvidia-cheatsheet.md`](nvidia-cheatsheet.md) for the full set of monitoring
and diagnostic commands.

> **Secure Boot:** Ubuntu's prebuilt NVIDIA modules are signed, so they load with
> Secure Boot on. Only if no prebuilt module matches your kernel does DKMS build
> one: apt then asks for a MOK password, which you confirm on the blue *MOK
> management* screen at the next boot.

## 2. Acer Predator control suite (optional)

For the Acer Predator Triton 300 SE (PT316-51s), [**predator-sense**](https://github.com/wobqqq/predator-sense)
adds a PredatorSense-style control stack for Linux: thermal profiles, a real
Turbo-button toggle, fan control, RGB keyboard, and battery/temperature
monitoring — all as simple console commands.

```bash
sudo ./install-predator-sense.sh
```

It clones the repo into `/usr/local/src/predator-sense` (re-running updates it to
the latest `main`) and runs its installer, which builds the driver with DKMS, so a
kernel update rebuilds it by itself. Log out and back in once afterwards, then:

```bash
profile      # thermal profile: quiet / balanced / balanced-performance / performance
turbo        # what the Turbo button toggles
fan          # fan curve, auto, max or a manual %
temps        # live temperatures and fan RPM
kb           # RGB keyboard colours, zones, effects, brightness
battery      # 80% charge limit, calibration
usbcharge    # USB charging while the laptop is off
dkms status linuwu-sense    # one "installed" line per kernel
```

Uninstall with `sudo /usr/local/src/predator-sense/uninstall.sh`, then reboot.
The driver is unsigned: with Secure Boot on, enrol the DKMS MOK at the next boot or
turn Secure Boot off. See the [predator-sense README](https://github.com/wobqqq/predator-sense)
for the details.

## 3. Bluetooth dropouts (Intel AX211)

The laptop's Intel AX211 Bluetooth sits on the internal USB bus (`8087:0033`).
USB power saving puts it to sleep between mouse and keyboard reports (autosuspend)
and USB2 LPM causes HCI timeouts, so a Bluetooth mouse or keyboard reacts only after
1–3 s, disconnects, or Bluetooth stays down after resume. Kernel, bluez and
linux-firmware updates change the timings, which is why it comes back after an
upgrade. The fix keeps the adapter awake:

| File | Setting |
|---|---|
| `/etc/modprobe.d/btusb.conf` | `options btusb enable_autosuspend=0` |
| `/etc/udev/rules.d/50-bluetooth-no-autosuspend.rules` | `power/control=on`, `usb2_hardware_lpm=0` for `8087:0033` |
| `/etc/bluetooth/main.conf` | `FastConnectable = true` in `[General]` — faster reconnect after sleep |

```bash
sudo ./fix-bluetooth.sh
sudo reboot
```

Battery use rises only slightly: the adapter just never enters deep sleep. Another
adapter needs its own ID in the udev rule (`lsusb | grep -i bluetooth`).

Check that it works:

```bash
cat /sys/module/btusb/parameters/enable_autosuspend          # N
for d in /sys/bus/usb/devices/*; do
  [ "$(cat $d/idVendor 2>/dev/null)" = 8087 ] && \
  echo "$d control=$(cat $d/power/control) lpm=$(cat $d/power/usb2_hardware_lpm)"
done                                                          # control=on lpm=disabled
grep '^FastConnectable' /etc/bluetooth/main.conf              # FastConnectable = true
```

If it breaks again:

- Check the three settings above. A bluez upgrade asks whether to keep your
  modified `main.conf`: keep it, or re-run the script.
- `sudo systemctl restart bluetooth`
- Boot the previous kernel from the GRUB menu; if Bluetooth works there, the new
  kernel or firmware is to blame — wait for the next update.
- Remove and re-pair the device: `bluetoothctl remove <MAC>`.
- Errors: `journalctl -k -b | grep -iE 'bluetooth|btusb|btintel'` and
  `journalctl -u bluetooth -b`. Bad signs: `hci0: command 0x.... tx timeout`,
  `Failed to send`, `Reset`, `Hardware error`. `policy_grace_timeout() Fallback
  profile connection failed` is harmless.

Undo it:

```bash
sudo rm /etc/modprobe.d/btusb.conf /etc/udev/rules.d/50-bluetooth-no-autosuspend.rules
sudo sed -i 's/^FastConnectable = true/#FastConnectable = false/' /etc/bluetooth/main.conf
sudo reboot
```

## 4. External USB Bluetooth adapter (built-in AX211 off)

Even with the fixes above the AX211 firmware still crashes now and then
(`hci0: Hardware error 0x0a/0x0c`), and its headset (HFP) audio is broken on Linux:
in mSBC the headset microphone records near silence, in CVSD it sounds muffled and
the kernel logs `hci0: corrupted SCO packet`. Windows avoids this by routing the
voice through the audio DSP, which Linux does not do on this laptop. The way out is
a USB adapter with a Realtek RTL8761B chip (Cudy BU530, TP-Link UB500, Ugreen CM390):
Ubuntu loads its firmware (`rtl_bt/rtl8761bu_fw.bin`) out of the box.

Plug the adapter in, then switch the built-in one off. Wi-Fi is not affected:

```bash
echo 'ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="8087", ATTR{idProduct}=="0033", ATTR{authorized}="0"' | sudo tee /etc/udev/rules.d/81-disable-intel-bt.rules
sudo udevadm control --reload
sudo reboot
```

Two adapters at once are possible but awkward: GNOME Settings shows only the
default one, and each pairing belongs to one adapter. After the reboot re-pair
every device in Settings → Bluetooth (keyboard, mouse, headphones). The rule is
in `/etc`, so updates keep it; without the USB adapter there is no Bluetooth at all
until it is plugged back in.

Check that it works:

```bash
bluetoothctl list                     # one controller: the USB adapter
for d in /sys/bus/usb/devices/*; do
  [ "$(cat $d/idVendor 2>/dev/null)" = 8087 ] && echo "$d authorized=$(cat $d/authorized)"
done                                  # authorized=0
```

For calls, keep the headphones in an A2DP codec (AAC or LDAC) and pick the laptop's
**Digital Microphone** as the input in Settings → Sound: an app that opens the
headset microphone switches the headphones to the mono, phone-quality HFP profile.

Undo it:

```bash
sudo rm /etc/udev/rules.d/81-disable-intel-bt.rules
sudo reboot
```

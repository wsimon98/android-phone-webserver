# 1. Phone setup

Do all of this before installing. Most "my server went down" stories come from skipping
part of this page.

## 1.1 Install Termux and its add-ons from F-Droid (or GitHub), NOT the Play Store

You need these apps, **all from the same place**:

| App | What it's for | Required? |
|---|---|---|
| **Termux** | the Linux environment everything runs in | yes |
| **Termux:Boot** | starts the server when the phone turns on | yes |
| **Termux:API** | lets the server schedule its own watchdog with Android | strongly recommended |
| **Termux:Widget** | home-screen buttons, e.g. "start webserver" | optional |

Get them from **F-Droid** (install the F-Droid app from https://f-droid.org, then search
"Termux"), or from the **GitHub releases** of each app (https://github.com/termux).

Why it matters:

* The Termux on the Google Play Store is a different, restricted build. This guide is
  written for the F-Droid/GitHub build.
* Android only lets the add-ons talk to Termux if they are signed with the same key.
  Termux from F-Droid plus Termux:Boot from GitHub will **not** work together. If you
  mixed them, uninstall all of them and reinstall from one place.

After installing **Termux:Boot**, open it once (it shows a short info screen). Android
will not run its boot scripts until it has been opened at least once.

## 1.2 Let Termux run in the background forever

Android is designed to stop apps running in the background. A web server is nothing but
a background app, so you have to tell the phone to leave it alone.

**All phones:**

* Settings → Apps → **Termux** → Battery → **Unrestricted** (on some phones: "Don't
  optimize"). Do the same for **Termux:Boot** and **Termux:API**.
* Settings → Apps → Termux → turn off **"Pause app activity if unused"** / "Remove
  permissions if app is unused".

**Samsung, extra:**

* Settings → Battery → Background usage limits → **Never sleeping apps** → add Termux,
  Termux:Boot and Termux:API.
* On the same screen turn off **"Put unused apps to sleep"**.

**Xiaomi, OnePlus, Huawei, etc.** have their own extra "battery saver" lists. The site
https://dontkillmyapp.com has step-by-step instructions for each brand.

## 1.3 Android 12 and newer: turn off the "phantom process" killer

Since Android 12, Android kills extra processes started by an app once there are more
than 32 of them across all apps. A web server (nginx, PHP, a database, the tunnel, your
apps) reaches that quickly, and Android then kills pieces of it without warning.

* **Android 14 and newer:** Settings → About phone → Software information → tap
  **Build number** 7 times to unlock Developer options. Then Settings → Developer options
  → turn on **"Disable child process restrictions"**.
* **Android 12 / 12L / 13:** there is no switch. You need a computer with `adb` once
  (USB debugging on). Run:

  ```
  adb shell "/system/bin/device_config set_sync_disabled_for_tests persistent"
  adb shell "/system/bin/device_config put activity_manager max_phantom_processes 2147483647"
  adb shell settings put global settings_enable_monitor_phantom_procs false
  ```

  The first two lines work on Android 12. The third works on 12L and 13. Running all
  three is harmless.

## 1.4 Give the phone a fixed address on your Wi-Fi

So that `http://<phone-ip>:8101` keeps working, and port forwarding (option B) keeps
pointing at the phone:

1. Settings → Wi-Fi → tap the gear next to your network → **MAC address type → Phone MAC**
   (also called "Use device MAC"). Phones normally use a random MAC per network, and some
   re-randomise it, which makes the router hand out a new IP address. The phone this guide
   was written on changed address once without warning, and SSH to the old address
   simply stopped connecting.
2. In your router's admin page, find **DHCP reservation** (or "static lease", "address
   reservation") and reserve an IP for the phone.

## 1.5 Power and heat

* Leave it plugged in. Turn on battery protection if your phone has it (Samsung:
  Settings → Battery → More battery settings → **Protect battery**), so it stops charging
  at 80-85% instead of sitting at 100% all day.
* Somewhere cool and ventilated. A phone in a case, in the sun, on a charger, will
  throttle and age fast.
* Turn off automatic system updates' auto-restart, or at least know that after an
  Android update the phone reboots (the server comes back by itself, see step 6).

## 1.6 Remote access to the phone (SSH), optional but very handy

Typing on a phone keyboard gets old. With SSH you can do everything from a computer on
the same Wi-Fi. The installer installs `openssh`; to use it:

1. In Termux: `passwd` (sets a password for Termux), or better, put your computer's public
   key into `~/.ssh/authorized_keys` on the phone.
2. From your computer: `ssh -p 8022 anything@<phone-ip>` (Termux ignores the user name).
3. Port **8022**, not 22: apps without root cannot use ports below 1024.

**Never** forward port 8022 on your router or put it in a Cloudflare tunnel.

Next: [2. Install](02-install.md)

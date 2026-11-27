# 9. Keep it running

Android kills background apps. A server that's down whenever Android feels like it is no
use, so this setup has four layers that bring it back:

| Layer | Started by | When | Survives Android killing Termux? |
|---|---|---|---|
| Boot script `~/.termux/boot/00-webserver` | Termux:Boot | phone start-up | n/a |
| Watchdog `~/bin/watchdog` | Android's JobScheduler (via Termux:API) | about every 15 min | **yes** |
| cron → `ensure-services` | crond in Termux | every 5 min | no (the watchdog brings cron back) |
| `site-watch` | ensure-services | every 20 s | no |

All of them call the same script, **`ensure-services`**, which checks each piece and
starts only what is down: sshd, MariaDB, php-fpm, nginx, the tunnel, site-watch, cron.

The watchdog is the important one. Android starts it, not Termux, so it still runs after
Android has killed every Termux process, which is exactly the situation the other layers
can't fix. Without it, the phone this guide was written on was once down for almost four
hours with nothing noticing.

## Checklist

1. **Termux:Boot** installed from the same source as Termux, and opened once.
2. **Termux:API** app installed (same source), and `pkg install termux-api` (the installer
   does this). Check the watchdog is registered:

   ```
   termux-job-scheduler -p
   ```

   should list job **1001** with a 900000 ms period. If not: `watchdog-install` and read
   its message.
3. Battery: Termux, Termux:Boot and Termux:API set to **Unrestricted**, and (Samsung) in
   **Never sleeping apps**. See [1.2](01-phone-setup.md#12-let-termux-run-in-the-background-forever).
4. Android 12+: phantom process killer off. See [1.3](01-phone-setup.md#13-android-12-and-newer-turn-off-the-phantom-process-killer).
5. A **wake lock**: the boot script and watchdog take one (`termux-wake-lock`). Termux's
   notification then says "wake lock held". You can also tap "Acquire wakelock" in the
   notification.

## Test it

* **Reboot the phone**, don't open anything, wait two minutes, then load a site from
  another device. `~/logs/boot.log` gets a line for every boot.
* **Swipe Termux away** from recent apps, wait 15 minutes, load a site.
* `tail ~/logs/watchdog.log` shows `ok` (nothing needed fixing) or `started: nginx ...`
  for every run.

## "Why did it die?"

When `ensure-services` has to restart something, it writes clues to
`~/logs/kill-evidence.log`:

* if the **Termux app PID changed** between entries, Android killed the whole app
  (low memory, force-stop, an app update);
* if it **stayed the same** but services had died, the phantom process killer took them:
  redo [step 1.3](01-phone-setup.md#13-android-12-and-newer-turn-off-the-phantom-process-killer).

## Home-screen button

With Termux:Widget installed, add the Termux widget to your home screen; it lists
`start-webserver`. One tap runs the boot script, which is handy after an update.

Next: [10. Updates and backups](10-updates-and-backups.md)

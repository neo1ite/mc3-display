# mc3-display

[Русская версия](README.ru.md)

Shows the RAM temperature on the 7-segment display of the **Thermalright MC-3 Digital** memory cooler on Linux.
The display measures nothing itself: without a program feeding it, its segments just run in a circle. `mc3-display`
reads the hottest DDR5 module (`spd5118` hwmon sensors) once a second and sends it over USB HID (0416:8001):
three digits, the degree sign and `C`; green below 50 °C, orange from 50, red from 65 (configurable).

It can also show **used memory** in GB (the display's `G` icon) and the **memory speed** in MT/s (the `MT` icon), alone
or in a loop with the temperature.

## Install (Debian, Ubuntu)

```
perl build-deb.pl
sudo apt install ./dist/mc3-display_*_all.deb
```

The package installs:

| What | Where |
|---|---|
| the program | `/usr/bin/mc3-display`, `man mc3-display` |
| udev rule — access without root; the cooler appearing starts the service | `/usr/lib/udev/rules.d/60-thermalright-mc3.rules` |
| system service — runs from boot, no user login needed | `/usr/lib/systemd/system/mc3-display.service` |
| options | `/etc/default/mc3-display` |

The service is hardened: a dynamic unprivileged user, access only to `hidraw`, read-only system, no network, low
priority, CPU ≤ 5 %, memory ≤ 64 MB. The memory speed is read from DMI (root only) once at start by `ExecStartPre=+`
and handed to the unprivileged process via `/run/mc3-display/mem-speed` — it cannot change until a reboot, the BIOS
sets it.

## Overheat

| RAM temperature | Display | Sound |
|---|---|---|
| below 50 °C | green | — |
| from 50 | orange | — |
| from 65 | red | short beep every 2.5 s |
| from 80 (the modules' limit 85 minus 5) | red, **blinking** | **siren** until it cools down |

Check it without heating: `sudo mc3-display --demo` (all four levels: 3 s each, the beep level 6 s).

Sound comes from the motherboard **PC speaker** (`pcspkr`; the package loads the driver at boot — Ubuntu blacklists
only its autoload — and gives the service write access to that device only), so it works without a user login.
`mc3-display-alarm` (user service) shows desktop notifications and plays the sound through PipeWire/PulseAudio
when there is no PC speaker.

## Options

```
# /etc/default/mc3-display, then: sudo systemctl restart mc3-display
MC3_OPTS="--cycle temp:8,mem:3,freq:3"   # temperature 8 s, used memory 3 s, memory speed 3 s
```

| Option | Meaning |
|---|---|
| `--mode temp\|mem\|freq` | what to show (default `temp`) |
| `--cycle MODE:SEC,...` | modes in a loop |
| `--warn N`, `--crit N` | colour thresholds, °C (50, 65); from crit — a beep every 2.5 s |
| `--alarm N` | siren and blinking, °C (default: the modules' limit minus 5 = 80) |
| `--sound auto\|off` | PC speaker sound |
| `--brightness %` | 0–100 |
| `--rotate` | the cooler is mounted upside down |
| `--once`, `--test`, `--icons`, `--text STR` | one-shot checks (stop the service first: one device) |

Full help — `mc3-display --help` or `man mc3-display` (in Russian).

## Without the package

```
perl mc3-display --test
```

Needs read/write access to `/dev/hidrawN` of the cooler — install the udev rule from `udev/`, or run as root.

## Protocol

64-byte HID reports: header `DA DB DC DD`, command 2, payload length, then RGB for each of the 31 LEDs (layout LC1):
three 7-segment digits, a 7-segment unit character and three icons (degree, `MT`, `G`). Brightness is RGB × 0.4 × %,
as the vendor software sends it. On `hidraw` the report number 0 goes first.

## Requirements

Linux with the `spd5118` hwmon driver (DDR5 SPD hub temperatures), Perl ≥ 5.30 (core modules only), systemd, udev;
`dmidecode` for the memory speed.

## License

Same terms as Perl 5 itself (Artistic License or GPL version 1 or later) — see [LICENSE](LICENSE).

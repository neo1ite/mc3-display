# Changelog

## 1.6.3 — 2026-11-27

- `--demo`: the crit level lasts 2 × `--beep-every` + 1 s (6 s) — three beeps, the pause between them is audible.

## 1.6.2 — 2026-11-27

- `--fake-temp` and `--demo` now reach the display below the siren level: the display mode read the real temperature
  again, so the demo showed the real value instead of 45, 55 and 70 °C (sound and level were right).
- The beep at the crit level lasts 0.3 s (was 0.15 s — easy to miss).

## 1.6.1 — 2026-11-27

- Notifications only on alarm (from crit and from the siren threshold) and «alarm cleared» after it, the same one at
  most once in 5 minutes: under load RAM sits right at 50–52 °C, a notification per threshold crossing was noise.
- The package warns when /etc/udev/rules.d/60-thermalright-mc3.rules overrides its udev rule.
- `sudo mc3-display --demo`: all levels for 3 s each (45, 55, 70, 82 °C — colours, beep, blinking with the siren); stops
  the service for the demo and starts it again (also when interrupted); no desktop notifications from the demo.

## 1.6.0 — 2026-11-27

- Overheat: from `--crit` (65 °C) a short beep every 2.5 s; from `--alarm` (the modules' own `temp1_crit` minus 5, i.e.
  80 °C) the temperature blinks and a siren sounds until the memory cools down. Sound — the motherboard PC speaker
  (`pcspkr`, works without a user login); `mc3-display-alarm` (user service) gives desktop notifications and fallback
  sound through PipeWire/PulseAudio when there is no PC speaker.
- `--fake-temp` to check levels, blinking and sound without heating.

## 1.5.0 — 2026-11-27

- Modes: `--mode temp|mem|freq` (temperature, used memory in GB with the `G` icon, memory speed in MT/s with the `MT`
  icon) and `--cycle MODE:SEC,...`; `--freq`, `--freq-file`, `--write-mem-speed` (DMI read once as root by the service).
- Debian package: hardened system service started by udev on plug-in and at boot, `/etc/default/mc3-display`.

## 1.3.1 — 2026-11-26

- First version: hottest DDR5 module temperature, degree icon, colour by the rounded value, `--rotate`, `--test`,
  `--icons`, `--text`, `--handshake`.

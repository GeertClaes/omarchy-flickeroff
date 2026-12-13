# FlickerOff

An on-screen Touch Bar guide for Omarchy. Turn off the flickering physical Touch Bar on a T2 MacBook and use FlickerOff on the screen above it to see where the keys are.

FlickerOff draws a floating strip of rounded keys where the physical Touch Bar sits. It is a *guide* — when the real panel is dark, flickering, or you just want to find a key by eye — and the keys are clickable too.

- **Icons mode** – the 10 special keys in 4 groups: display brightness −/+, keyboard backlight −/+, rewind / play-pause / forward, mute / volume −/+. Mac-style icons, drawn on a canvas.
- **Fn mode** – hold `Fn` and the strip switches live to `F1`–`F12`, exactly like the hardware (it reads the `hid-appletb-kbd` driver mode from sysfs, no extra permissions).
- **Follows your theme** – colours come from the active Omarchy theme (falls back to Catppuccin Mocha).
- **Clickable** – brightness and volume go through Omarchy's own scripts, media keys through MPRIS. Turn it off and it becomes a click-through visual guide.

It does **not** drive the physical Touch Bar (that is what MarchyBar, touchbard, tiny-dfr and friends do). It only draws an overlay, so it works alongside any of them — or with the physical panel switched off.

Tuned and tested on a 13" 2020 MacBook Pro (T2) running Omarchy. Other models: use `"preset": "custom"` (see below).

## Dependencies

None beyond a standard Omarchy install. FlickerOff runs inside the Omarchy shell (`Quickshell`) and uses only what Omarchy already ships:

- `Quickshell` with its Wayland layer-shell and MPRIS support (media keys)
- Omarchy's own helpers `omarchy-brightness-display`, `omarchy-brightness-keyboard` and `omarchy-audio-output-volume` (clickable brightness and volume keys)
- The `hid-appletb-kbd` driver of a T2 MacBook, whose mode file is read to follow `Fn`

No extra packages are required, and FlickerOff needs no administrator rights.

## Install

```sh
omarchy plugin add https://github.com/GeertClaes/omarchy-flickeroff --enable
```

`--enable` places the keyboard icon in the bar (right section by default). Click it to show/hide the overlay.

Test a local checkout before publishing:

```sh
omarchy plugin validate ~/Projects/omarchy-flickeroff
omarchy plugin add file://$HOME/Projects/omarchy-flickeroff --enable   # needs a git checkout (git init + commit)
```

## Remove

```sh
omarchy plugin remove io.github.geertclaes.flickeroff
```

This removes the plugin from `~/.config/omarchy/plugins/` and its bar entry. If you added a keybind for it, delete that line from `~/.config/hypr/bindings.lua` yourself. FlickerOff never edits your Hyprland or Omarchy configuration.

## Toggle with a keybind

```sh
omarchy-shell io.github.geertclaes.flickeroff toggle   # also: show | hide | status
```

Omarchy 4.x Hyprland (`~/.config/hypr/bindings.lua`):

```lua
o.bind("SUPER + ALT + T", "Toggle on-screen Touch Bar", "omarchy-shell io.github.geertclaes.flickeroff toggle")
```

On a Mac keyboard that is ⌘ + ⌥ + T. (`omarchy-shell shell toggle io.github.geertclaes.flickeroff` works too.)

## Settings

The widget's entry in `~/.config/omarchy/shell.json` carries the options (the manifest also declares them as a schema for Omarchy's widget editor):

```json
{ "id": "io.github.geertclaes.flickeroff", "showBackground": true, "backgroundOpacity": 70, "iconScale": 140 }
```

| Option | Default | What it does |
|---|---|---|
| `showBarIcon` | `true` | Keyboard icon in the bar. Off = keybind / IPC only. |
| `showOnStart` | `false` | Show the overlay at login. |
| `layout` | `"auto"` | `auto` follows the real Touch Bar (Fn → F-keys); `media` / `function` pin one layout. |
| `clickable` | `true` | Off = visual guide only, clicks pass through. |
| `screenName` | `"eDP-1"` | Output to draw on (`hyprctl monitors`). Falls back to the first screen. |
| `followTheme` | `true` | Omarchy theme colours; off = Catppuccin Mocha. |
| `showBackground` | `false` | Draw a bar behind the keys (off = floating keys only). |
| `backgroundOpacity` | `85` | Bar background opacity, 0–100 %. |
| `keyOpacity` | `100` | Key opacity, 10–100 %. |
| `stripHeight` | `56` | Strip height in px. |
| `cornerRadius` | `11` | Key corner radius in px. |
| `iconScale` | `125` | Icon size in %. |
| `fnFontSize` | `16` | F-key label size in px. |
| `showOutline` | `false` | Accent-coloured outline of the strip, for calibrating. |
| `preset` | `"mbp13-2020"` | `mbp13-2020` or `custom`. |
| `marginLeft`, `marginRight` | 185, 125 | *custom only.* Screen edge → Touch Bar glass edge. |
| `specialInsetLeft`, `specialInsetRight` | 118, 127 | *custom only.* Inset of the icon layout inside the glass. |
| `bottomMargin` | 6 | *custom only.* |
| `fnInset`, `fnSpacing` | 46, 13 | *custom only.* F-key row margin and gap. |
| `keyGap`, `outerGroupGap`, `midGroupGap` | 11, 78, 82 | *custom only.* Gap in a group / between groups 1-2 and 3-4 / between groups 2-3. |

All lengths are logical pixels on the chosen output (the 13" panel is 2048 wide).

### Other MacBook Pro models (15" / 16", other scales)

Only the 13" 2020 geometry is measured. For another machine set `"preset": "custom"`, turn on `"showOutline": true`, switch the real Touch Bar on (see below) and nudge `marginLeft` / `marginRight` until the outline sits on the glass, then adjust the two `specialInset*` values and the three gap values until each key lands on a real one. Presets for more models are welcome as pull requests (`Presets.js`).

## Turning off the flickering physical Touch Bar (T2 Macs)

On some T2 MacBooks the physical Touch Bar flickers. Keeping it dark permanently requires a few system-level steps because of how the T2 kernel drivers load:

- On Omarchy T2 installs, `t2bce_vhci` loads in the **initramfs** (so the keyboard works at the LUKS unlock prompt), which loads `hid_appletb_bl` and `hid_appletb_kbd` before `/` is mounted — so `/etc/modprobe.d/appletb.conf` is ignored unless the initramfs is rebuilt. If `autodim` stays enabled, waking from idle resets brightness back to `2` on the next keypress.
- Even with `brightness=0` and `autodim=0`, `hid_appletb_kbd` unconditionally sets brightness back to `2` when it probes at boot, so a udev rule is needed to power the backlight down (`bl_power=4`).
- Waking from suspend can re-light the panel on T2 hardware, so a `systemd/system-sleep` hook turns it back off on resume.

### Option A: Opt-in helper script

The repository includes an auditable, opt-in script at `scripts/touchbar-backlight.sh`. FlickerOff itself **never** runs it — run it manually only if you want it to apply or revert the system changes below:

```sh
# inspect current runtime and persistent state (no administrator rights needed)
./scripts/touchbar-backlight.sh status

# as administrator: disable persistently, revert, or toggle temporarily for calibration
./scripts/touchbar-backlight.sh disable
./scripts/touchbar-backlight.sh enable
./scripts/touchbar-backlight.sh temp-on
./scripts/touchbar-backlight.sh temp-off
```

### Option B: Manual steps

1. Create `/etc/modprobe.d/appletb.conf` so `hid_appletb_bl` starts dark and `hid_appletb_kbd` never auto-dims or restores brightness on keypress:

```sh
# as administrator, create /etc/modprobe.d/appletb.conf containing:
options hid_appletb_bl brightness=0
options hid_appletb_kbd autodim=0
```

2. Rebuild the initramfs / UKI so `/etc/modprobe.d/appletb.conf` is bundled into early boot (on Omarchy with Limine, run `limine-mkinitcpio` as administrator; otherwise `mkinitcpio -P`).

3. Add a udev rule at `/etc/udev/rules.d/99-appletb-off.rules` to power down the backlight after `hid_appletb_kbd` probes at boot (setting `bl_power="4"` puts `appletb_backlight` in powerdown so brightness writes cannot re-light it):

```udev
ACTION=="add", SUBSYSTEM=="backlight", KERNEL=="appletb_backlight", ATTR{bl_power}="4", ATTR{brightness}="0"
```

4. Mask `systemd-backlight@backlight:appletb_backlight.service` so systemd does not save or restore the old brightness.

5. Add an executable resume hook at `/etc/systemd/system-sleep/appletb-off` so the Touch Bar stays off after suspend:

```sh
#!/bin/sh
if [ "$1" = "post" ]; then
  sleep 0.5
  echo 0 > /sys/class/backlight/appletb_backlight/bl_power
  echo 1 > /sys/class/backlight/appletb_backlight/brightness
  sleep 0.1
  echo 0 > /sys/class/backlight/appletb_backlight/brightness
  echo 4 > /sys/class/backlight/appletb_backlight/bl_power
fi
```

6. Apply immediately (without waiting for a reboot) by writing as administrator:
   - `0` to `/sys/module/hid_appletb_kbd/parameters/autodim`
   - `4` to `/sys/class/backlight/appletb_backlight/bl_power`
   - `0` to `/sys/class/backlight/appletb_backlight/brightness`

To light the panel again temporarily, for example while calibrating the alignment, write (as administrator) `0` to `/sys/class/backlight/appletb_backlight/bl_power` and `2` to `brightness`; write `4` to `bl_power` and `0` to `brightness` when done.

While the panel is dark the driver mode is still readable, so FlickerOff keeps following `Fn`.

## How it works

- A bar-widget plugin (`BarWidget.qml`) provides the icon, the IPC target and a per-monitor "leader" that owns the overlay.
- `TouchBarOverlay.qml` is a Quickshell `PanelWindow` on the overlay layer (no keyboard focus, no exclusive zone).
- `Presets.js` resolves, clamps and defaults the widget's settings (unit-tested: `node tests/presets.test.mjs`).
- `Icon.qml` draws the Mac-style icons on a Canvas, tinted with the theme.

## License

MIT

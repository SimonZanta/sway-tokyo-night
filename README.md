# sway-tokyo-night

![Tokyo Night sway desktop with a floating waybar](screenshots/desktop.png)

**Tokyo Night on sway for Ubuntu. Floating pill bar, every app themed, and each monitor gets its own configurable workspaces, icons and startup apps.**

| | |
|---|---|
| **OS** | Ubuntu 26.04 |
| **WM** | Sway 1.11 (screenshots taken on SwayFX, which is optional) |
| **Bar** | waybar |
| **Launcher / menus** | fuzzel |
| **Terminal** | foot |
| **Notifications** | mako |
| **Lock screen** | gtklock (a themed swaylock config is included too) |
| **Fonts** | Ubuntu + Symbols Nerd Font (the Nerd Font symbols are bundled in `fonts/`) |
| **Wallpaper** | [alchem1no/tokyonight-wallpapers](https://github.com/alchem1no/tokyonight-wallpapers) |

## Screenshots

Three foot windows tiled: fastfetch, htop, and the git log of this repo.

![Three tiled foot terminals running fastfetch, htop and git log](screenshots/tiling.png)

`Super+d` opens fuzzel. Snap apps show up in the list too.

![fuzzel app launcher over tiled windows](screenshots/launcher.png)

`Super+Shift+e` (or the power button on the bar) opens the power menu.

![fuzzel power menu with Lock, Logout, Reboot and Shutdown](screenshots/power-menu.png)

## Install

Ubuntu only, the script uses apt.

```sh
git clone https://github.com/SimonZanta/sway-tokyo-night.git
cd sway-tokyo-night
./install.sh
```

`install.sh` installs sway, swaybg, waybar, mako, fuzzel, foot, gtklock, swaylock, blueman, network-manager-gnome, pulseaudio-utils, playerctl, brightnessctl, grim, jq and the Ubuntu font. It then copies `config/` into `~/.config`, puts the Nerd Font symbols into `~/.local/share/fonts`, and reloads sway and mako if sway is already running.

The autostart reads the layout in `~/.config/sway/layout.json` and checks which programs are actually installed before launching them, so a machine with only some of the apps (or no Snap) still boots cleanly.

**It overwrites your existing configs** for those apps. No backup is made, so copy your `~/.config` folders somewhere first if you care about them.

## Interactive menu (optional)

`cli.mjs` is a small interactive Node.js menu (built with [Inquirer.js](https://github.com/SBoudrias/Inquirer.js)) for the helper scripts, divided into sections with dividers. Node.js 20.17+ or 22.13+ is required.

```sh
npm install
npm run menu        # or: node cli.mjs
```

Sections and commands:

- **Install**: `install.sh`
- **Sway sessions (GDM)**: `setup-integrated-session.sh`, `setup-unsupported-session.sh`, `remove-sessions.sh`
- **Sway layout**: `apply-layout.sh` (update on the fly), or apply and launch all configured apps
- **Exit**

Use the arrow keys and `Enter` to pick a command. It runs in the repository root with its output shown in the terminal, so `sudo` password prompts work normally, and the menu returns when the command finishes. `Ctrl+C` exits.

## Things you need to change

This is my actual setup, so a few bits are personal. After installing:

| What | Where | Why |
|---|---|---|
| Layout & autostart | `~/.config/sway/layout.json` | Monitors and workspaces left to right, the apps started on each workspace and their icons. See [Monitors, workspaces and autostart](#monitors-workspaces-and-autostart). Run `~/.config/sway/apply-layout.sh` after editing to apply it on the fly. |
| Icons | `~/.config/sway/icons.json`, `~/.config/sway/icons.local.json` | Built-in icon names and glyphs. Put your own icons in `icons.local.json`. |
| Popup size | `~/.config/sway/apply-popup-scale.sh` | Popups scale with the display by default. Set `SWAY_UI_SCALE=0.9` (or another factor) when running the script to override the automatic size. |
| Keyboard layout | `~/.config/sway/config` | `us` + `cz` (qwerty), switched with `Alt+Shift`. Change `xkb_layout`. |

There are no monitor names to change either: the outputs are detected at startup, left to right.

## Monitors, workspaces and autostart

Everything about monitors, workspaces and startup apps is defined in **`~/.config/sway/layout.json`**. The default file reproduces the setup: monitor 1 has terminal, code and database, monitor 2 has web, music and document.

Monitors are listed **left to right** (`monitors[0]` is the leftmost screen) and workspaces inside each monitor are listed **left to right** (the first workspace is the leftmost one). You can define as many monitors and workspaces as you like: at startup only as many monitor definitions as there are connected outputs are used, from the left, and definitions for missing monitors are ignored (their workspaces are not created and their apps are not started).

```json
{
  "monitors": [
    {
      "workspaces": [
        { "apps": ["foot", "foot"], "icon": "terminal" },
        { "apps": [], "icon": "code" },
        { "apps": ["dbeaver"], "icon": "database" }
      ]
    },
    {
      "workspaces": [
        { "apps": ["browser"], "icon": "browser" },
        { "apps": ["spotify"], "icon": "music" },
        { "apps": [], "icon": "document" }
      ]
    }
  ]
}
```

- Each entry in `monitors` is one monitor, left to right. Each `workspaces` entry is one workspace on that monitor, left to right.
- `"icon"` is optional: it is an icon name from the list below, or your own glyph/name. If it is missing or empty, the workspace shows its slot number.
- `"apps"` is a list of programs to start on that workspace. Only apps that are actually installed are launched; the rest are skipped silently. `"apps": []` creates an icon-only workspace.
- You can use these aliases instead of full program names:

| Alias | Starts |
|---|---|
| `browser` | the first installed of Chrome, Chromium, Brave, Firefox |
| `chrome` / `chromium` / `firefox` / `brave` | the first installed of that browser family |
| `terminal` | `foot` |
| `dbeaver`, `spotify` | DBeaver, Spotify (including the Snap install) |

Any other string is run as a command as long as its first word is installed, e.g. `"apps": ["foot", "dbeaver"]`. To open several browsers on one workspace, list them (`["chrome", "firefox", "brave"]`); every installed one is launched.

The default layout is the two-monitor setup. If you only have one monitor and still want the browser and Spotify, put them on monitor 1's workspaces or add another workspace to monitor 1.

### Updating on the fly

After editing `~/.config/sway/layout.json`, run:

```sh
~/.config/sway/apply-layout.sh
```

It reassigns the workspaces to the connected outputs, regenerates the Waybar workspace icons (and reloads Waybar), and starts the apps for new or empty workspaces. Workspaces that already have windows are left as they are. New windows of the apps it starts are moved to their workspace automatically. Other options:

```sh
~/.config/sway/apply-layout.sh --all        # (used at login) launch every configured app
~/.config/sway/apply-layout.sh --no-launch  # only reassign workspaces and refresh icons
```

At login `autostart.sh` updates the popup scaling and runs `apply-layout.sh --all --wait`.

### Switching workspaces

`Super+1` takes you to workspace 1 **of the monitor you're on**; `Super+0` is workspace 10. `Super+t` opens the next free workspace on the current monitor and `Super+Shift+t` moves the focused window to a new one. Extra workspaces above the ones in `layout.json` are renumbered so there are never gaps. Under the hood workspaces are named like `201:1` (monitor 2, slot 1), but the bar only shows the icon.

### Icons

Icons use the bundled Symbols Nerd Font. Built-in names live in `~/.config/sway/icons.json`. To add or override icons, create **`~/.config/sway/icons.local.json`** (or put it in `config/sway/` before running `install.sh`) with a JSON object mapping names to glyphs:

```json
{
  "my-icon": "󰀄"
}
```

Then use `"icon": "my-icon"` in `layout.json`. You can also put a literal glyph or character directly in `"icon"`; anything that is not a known icon name is used as-is. `icons.local.json` overrides built-in names and keeps the rest.

All built-in icons:

| Name | Icon | Name | Icon |
|---|---|---|---|
| `terminal` | 󰆍 | `code` | 󰅩 |
| `database` | 󰆼 | `browser` | 󰖟 |
| `web` | 󰖟 | `music` | 󰝚 |
| `document` | 󰈙 | `folder` | 󰉋 |
| `chat` | 󰭹 | `email` | 󰇮 |
| `calendar` | 󰃭 | `settings` | 󰒓 |
| `camera` | 󰄀 | `games` | 󰊖 |
| `image` | 󰋩 | `video` | 󰕧 |
| `phone` | 󰏲 | `lock` | 󰌾 |
| `wifi` | 󰖩 | `work` | 󰃖 |
| `monitor` | 󰍹 | `user` | 󰀄 |
| `shopping` | 󰄐 | `health` | 󰋑 |
| `notes` | 󰏫 | `calculator` | 󰃬 |
| `cloud` | 󰅟 | `downloads` | 󰇚 |
| `notifications` | 󰂚 | `favorites` | 󰓎 |
| `fire` | 󰈸 | `palette` | 󰏘 |
| `tools` | 󱁤 | `finance` | 󰠟 |
| `movie` | 󰎁 | `tv` | 󰔂 |
| `printer` | 󰐪 | `keyboard` | 󰌌 |
| `mouse` | 󰍽 | `headphones` | 󰋋 |
| `microphone` | 󰍬 | `translate` | 󰗊 |
| `flag` | 󰈻 | `search` | 󰍉 |
| `home` | 󰋜 | `rss` | 󰑫 |
| `clipboard` | 󰅇 | `apps` | 󰣆 |
| `puzzle` | 󰐱 | `rocket` | 󰑣 |
| `clock` | 󰥔 | `timer` | 󱎫 |
| `battery` | 󰁹 | `network` | 󰛳 |
| `server` | 󰒋 | `docker` | 󰡨 |
| `git` | 󰊢 | `cube` | 󰆦 |
| `spotify` | 󰓇 | `firefox` | 󰈹 |
| `linux` | 󰌽 | `tags` | 󰅴 |
| `file-code` | 󰈮 | `chart` | 󰄪 |
| `book` | 󰂽 | `lightning` | 󱐋 |
| `sun` | 󰖙 | `moon` | 󰖔 |
| `school` | 󰑴 | `news` | 󰎕 |
| `cash` | 󰄔 | `bank` | 󰁰 |
| `store` | 󰓜 | `airplane` | 󰀝 |
| `car` | 󰄋 | `bike` | 󰂣 |
| `coffee` | 󰅶 | `food` | 󰉚 |
| `bed` | 󰋣 | `trophy` | 󰔸 |
| `gift` | 󰹄 | `shield` | 󰒘 |
| `key` | 󰌆 | `robot` | 󰚩 |
| `atom` | 󰝨 | `flask` | 󰂓 |
| `map` | 󰍍 | `tag` | 󰓹 |
| `bookmark` | 󰃀 |  |  |

## Popup scaling

Fuzzel (launcher, power menu and notification action menu) and mako notifications scale with the display. The focused output's logical height is compared with a 1440p reference and multiplied by a 1.2 base, so the same popup keeps roughly the same relative size at 720p, 1080p, 1440p or 4K, and output scaling (`swaymsg output ... scale`) is respected too. In practice the factor is 0.60 at 720p, 0.90 at 1080p, 1.20 at 1440p and 1.80 at 4K. Fuzzel uses `dpi-aware=no`, so a laptop panel's physical DPI does not inflate it independently of the screen size.

The defaults live in two generated include files, imported by the normal configs:

- `~/.config/fuzzel/sway-popup.ini` — font, padding, line height, border width and radius
- `~/.config/mako/sway-popup.conf` — font, width, padding, margin, border and icon size

Both are written by `~/.config/sway/apply-popup-scale.sh`. It runs automatically at login (`autostart.sh`, and before mako starts), and reloads mako if it is already running. After changing resolution or connecting a different monitor, run it again:

```sh
~/.config/sway/apply-popup-scale.sh
```

Tune the automatic size or override it completely when needed:

```sh
SWAY_UI_BASE_SCALE=1.3 ~/.config/sway/apply-popup-scale.sh
SWAY_UI_SCALE=0.9 ~/.config/sway/apply-popup-scale.sh
SWAY_UI_REFERENCE_HEIGHT=1080 ~/.config/sway/apply-popup-scale.sh
```

`SWAY_UI_SCALE` sets an exact factor and ignores the screen size, while `SWAY_UI_BASE_SCALE` keeps automatic scaling and makes every popup larger or smaller relative to the screen.

Do not edit the two generated include files directly; edit the scaling defaults in `config/sway/apply-popup-scale.sh` and reinstall or rerun it.

## The bar

Floating waybar at the top, rounded and slightly see-through, with every module in its own pill.

**Left**
- **Workspaces**: icons from `layout.json` (see above). Focused is a blue pill, urgent is red.
- **Sway mode**: an orange pill when you're in a mode like resize.
- **Window title**: the focused window, cut at 50 characters.

**Centre**
- **Clock**: `HH:MM`, click to flip to the date (`Mon 20.11.2026`), hover for a month calendar with week numbers and today in red.

**Right**
- **Spotify**: `artist - title` of what's playing, via playerctl. Spotify only.
- **Keyboard layout**: `us` / `cz`, click to switch.
- **VPN**: the active VPN name in green, or a dimmed icon when off. Left click opens nm-connection-editor. Right click disconnects the active VPN, or connects the first one set up in NetworkManager and asks for the password in a small floating foot window.
- **Bluetooth**: the icon, or the connected device with its battery %. Hover lists connected devices, left click opens blueman-manager, right click turns Bluetooth on or off.
- **Network**: IP on ethernet, SSID on wifi, red `offline` when there's nothing. Hover shows interface, IP/CIDR, gateway and live up/down speed. Click opens nm-connection-editor.
- **Volume**: icon + %, switches to a headphone icon on headphones. Scroll for 5% steps, click to mute.
- **Battery**: on a laptop, icon + %, with a charging icon when plugged in, yellow below 30% and red below 15%; hover shows the time left. On a desktop it's a dimmed plug icon instead.
- **Tray**: for apps that add an icon. The blueman icon is turned off, since the Bluetooth pill already covers it.
- **Power**: same menu as `Super+Shift+e`.

## Shortcuts

`Super` is the Windows key.

### Added by this setup

| Keys | Does |
|---|---|
| `Super+d` | App launcher (fuzzel, includes snap apps) |
| `Super+Shift+e` | Power menu: Lock, Logout, Reboot, Shutdown |
| `Super+l` | Lock screen (gtklock) |
| `Super+n` | Pick an action from a notification |
| `Super+1` ... `Super+0` | Go to workspace N on this monitor |
| `Super+Shift+1` ... `Super+Shift+0` | Move window to workspace N on this monitor |
| `Super+t` | New workspace on this monitor |
| `Super+Shift+t` | Move window to a new workspace |
| `Super+PageUp` / `Super+PageDown` | Previous / next workspace |
| `Super+Ctrl+Shift+Left` / `Right` | Focus the monitor to the left / right |
| `Alt+Shift` | Switch keyboard layout (us / cz) |
| `Print` | Full screenshot with grim (no notification) |
| Media keys | Volume, mic mute, play/pause/next/prev/stop, brightness. These work on the lock screen too. |

Heads up: **`Super+l` locks the screen instead of focusing right.** Use `Super+Right` to focus right. `Super+Shift+l` still moves the window right.

### Standard sway keys (kept)

| Keys | Does |
|---|---|
| `Super+Return` | Terminal (foot) |
| `Super+Shift+q` | Close window |
| `Super+h/j/k` or arrows | Move focus |
| `Super+Shift+h/j/k/l` or arrows | Move window |
| `Super+b` / `Super+v` | Split horizontal / vertical |
| `Super+s` / `Super+w` / `Super+e` | Stacking / tabbed / toggle split |
| `Super+f` | Fullscreen |
| `Super+Shift+space` | Toggle floating |
| `Super+space` | Switch focus between tiling and floating |
| `Super+a` | Focus parent |
| `Super+Shift+minus` / `Super+minus` | Send to / show scratchpad |
| `Super+r` | Resize mode (h/j/k/l or arrows, Enter or Esc to leave) |
| `Super+Shift+c` | Reload config |
| `Super` + left drag / right drag | Move / resize window |

## Notifications and lock screen

**mako** sits top right: rounded, blue border, gone after 5 seconds. It is 360px wide at 1× scale (324px at 1080p, 432px at 1440p) and scales with the display (see [Popup scaling](#popup-scaling)). Critical ones get a red border and stay until you dismiss them. Blueman prompts that need an answer (pairing and so on) also stay put. `Super+n` lets you pick a notification action in fuzzel.

**gtklock** gets the Tokyo Night background, a big 72px blue clock, a rounded password field and a blue unlock button.

## SwayFX (optional)

The screenshots are from [SwayFX](https://github.com/WillPower3309/swayfx). `install.sh` only installs plain sway, and everything works fine there. If you install SwayFX yourself, there's an extra config with blur, shadows, 10px rounded corners, animations and a blurred bar:

```sh
sway -c ~/.config/sway/config-fx
```

## GPU sessions: integrated and external

Sway refuses to start when it finds a GPU using a driver it does not support, such as a proprietary or otherwise unsupported driver. Two helpers register GDM sessions for the two ways around it:

| Situation | Run | Session to pick |
|---|---|---|
| The machine has a supported integrated GPU | `./setup-integrated-session.sh` | **Sway (integrated GPU)** |
| Sway should use the external GPU, including a desktop with only an external GPU | `./setup-unsupported-session.sh` | **Sway (unsupported GPU)** |

Both sessions append Sway's output to `logs/error.log` in the project root (the setup helper creates the `logs/` directory). Re-run the setup helper after updating these files so the login entry includes the redirection; the change takes effect on the next login.

The integrated helper is the clean option when the integrated GPU can drive your screen. It sets `WLR_DRM_DEVICES`, so wlroots opens only that DRM device and unsupported drivers are never checked. The compositor runs on the integrated GPU, while the external GPU stays available to compute workloads.

`WLR_DRM_DEVICES` is a colon-separated list in wlroots, so a `/dev/dri/by-path/pci-...` device name (which contains colons) cannot be passed directly — wlroots would split it into nonexistent paths. The helper therefore creates a colon-free symlink, `/etc/sway/integrated-gpu`, pointing at the detected device and passes that to sway.

Run the helper; it finds the integrated/primary supported GPU, prints it, points the symlink at it, and registers a GDM session that launches sway with only that device:

```sh
./setup-integrated-session.sh
```

The session starts sway with `WLR_DRM_DEVICES=/etc/sway/integrated-gpu`, so unsupported drivers are never opened. Log out and pick **Sway (integrated GPU)** at the login screen (or test it from a TTY with `WLR_DRM_DEVICES=/etc/sway/integrated-gpu sway`). Inside sway:

```sh
swaymsg -t get_outputs   # outputs driven by the supported GPU
```

The catch: on a laptop the internal panel is usually on the integrated GPU, but an external port may be wired to the external GPU. An integrated-only sway cannot drive that output, so this is a single-monitor setup unless the port is wired to the supported GPU. Desktops with only an external GPU should use the unsupported session below.

## External GPU (`--unsupported-gpu`, experimental)

If sway needs to drive outputs on the external GPU — or the machine has no integrated GPU, like a desktop with only an external GPU — register the experimental session:

```sh
./setup-unsupported-session.sh
```

This writes a GDM entry that runs `sway --unsupported-gpu`, letting it open the external GPU even when its driver is unsupported.

Pick **Sway (unsupported GPU)** at login. Sway still prefers the boot GPU as its primary renderer, but it can also use the external GPU for outputs.

This is **unsupported**: sway warns about unsupported drivers for a reason. It generally works with recent drivers, but expect glitches, and don't report crashes upstream. If it misbehaves and you have a supported integrated GPU, fall back to the integrated-only session above.

## Switching and cleanup

Both session entries can exist at the same time — the login screen simply shows both, so you can switch by choosing the other one. If the integrated session cannot drive all your outputs, register the external session too:

```sh
./setup-unsupported-session.sh
./remove-sessions.sh integrated
```

If the integrated session exits straight back to the login screen, check `logs/error.log` in the project root (sessions started before logging was added are in `journalctl -b`): messages like `Unable to open /dev/dri/by-path/pci-... as KMS device` mean the device path was split at colons. Re-run `./setup-integrated-session.sh` to recreate the colon-free symlink and the session entry.

To remove the generated entries completely (the helper's `/etc/sway/integrated-gpu` symlink is removed too):

```sh
./remove-sessions.sh              # both
./remove-sessions.sh integrated   # only the integrated one
./remove-sessions.sh unsupported  # only the unsupported one
```

## Colours

Straight Tokyo Night:

| | |
|---|---|
| Background | `#1a1b26` |
| Text | `#c0caf5` |
| Blue | `#7aa2f7` |
| Purple | `#bb9af7` |
| Green | `#9ece6a` |
| Yellow | `#e0af68` |
| Red | `#f7768e` |
| Teal | `#73daca` |

## Credits

Wallpaper from [alchem1no/tokyonight-wallpapers](https://github.com/alchem1no/tokyonight-wallpapers) (Unlicense). Colours from the Tokyo Night theme.

If you end up using this, a star helps other people find it.

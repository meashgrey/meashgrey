# NixOS desktop configuration

The flake configures the `nixos` host and the `ashgrey` Home Manager user.
Copy the contents of this directory to `/etc/nixos`, then run
`sudo nixos-rebuild build --flake /etc/nixos#nixos` before switching.

## Layout

- `flake.nix` pins inputs via `flake.lock` and wires NixOS to Home Manager.
- `configuration.nix` holds host settings and imports system modules from `modules/`.
  Generate the local, Git-ignored `hardware-configuration.nix` for the target machine.
- `home.nix` imports user modules from `home/`, alongside the application files they manage.
- `system-packages.nix` lists the host profile packages. `packages/` holds
  local package definitions. `scripts/` holds operational scripts
  and the implementation of the packaged `record-screen` command.

## Codex

System defaults, including the status line, live in `/etc/codex/config.toml`.
Codex can write `~/.codex/config.toml` for interactive preferences, MCP
servers, and project trust. User settings override the system defaults; remove
an overriding user setting to restore its Nix-managed default. Keep credentials
and user state out of this repository and the Nix store.

On the first switch from the former Home Manager-managed config, Home Manager
should remove its old symlink. If it remains, verify it points to a Home
Manager store path and remove that symlink before using `/statusline`. Preserve
any regular user config file; do not remove it.

## Niri and DMS

The files under `home/niri/` and `home/dms/settings.json` are initial defaults.
Home Manager copies them only when the corresponding target does not exist.
Existing files and symlinks, including dangling symlinks, are left untouched
on activation and rollback. DMS and Niri can modify their files normally;
rebuilding does not undo those changes. To update the defaults for future
installations, run the synchronization script from the repository root as the desktop user:

```sh
./dotfiles/scripts/sync-desktop-config.sh --dry-run --pull-only
./dotfiles/scripts/sync-desktop-config.sh --pull-only
```

The cursor theme follows the wallpaper palette through the `bibata` Matugen
template in `home/dms.nix`. `home/dms/bibata-cursors.nix` rebuilds the Bibata
themes with the physical cursor sizes (`logical * 2`) that Qt's Wayland
backend asks for; without them Qt fell back to drawing a smaller bitmap 1:1
and the pointer looked oversized in WeChat. WeChat keeps the cursor theme it
loaded at startup in memory, so changing the wallpaper while it runs updates
every other app's cursor but not WeChat's until it is restarted.

The script syncs the Niri config and five DMS fragments, DMS settings,
VSCodium settings and keybindings, and Codex skills into `dotfiles/`.
It respects `XDG_CONFIG_HOME` for desktop settings and `CODEX_SKILLS_DIR`
for skills. Missing desktop files leave their existing seeds in place and
prevent deployment. `--dry-run` previews the changes. `--pull-only` limits
the operation to syncing into the repository. By default, the script also
copies `dotfiles/` into `/etc/nixos` via sudo, excluding `.git` and `result`.
It replaces matching paths, preserves unrelated files, and leaves the
rebuild to `nixos-rebuild`. Review the synced settings before sharing them.

The Fcitx5 profile comes from `i18n.inputMethod.fcitx5.settings` in
`modules/input-method.nix`.

The dynamically generated `home/niri/dms/colors.kdl` is excluded from the
sync script. Its tracked copy is a first-install seed; DMS updates the live
file when the theme changes. Generated Matugen output and `bibata-cursor.kdl`
also stay in the user configuration directory. Templates and the Bibata
preset palette remain in the repository so the setup can be reproduced.

The `home/niri/dms/*.kdl` files are initial seeds for the includes in
`config.kdl`. DMS manages the live copies thereafter.
For example, display settings changed through DMS are machine-specific and are
not reapplied from the repository on every activation. To reproduce such a
change on a fresh machine, update the corresponding seed in the repository.

DMS stores wallpaper selection and cycling state separately in
`~/.local/state/dms/session.json`; that state and wallpaper images are not
managed here. Back them up separately to reproduce the current wallpaper.
Do not copy the whole session file into the repository without reviewing it,
because it can contain machine-specific and private state.

For the latest desktop settings on a new device, back up and restore the
relevant writable user data separately: `~/.config/niri/`, `~/.config/dms/`
(or `~/.config/DankMaterialShell/`), `~/.config/fcitx5/`,
`~/.local/share/fcitx5/`, `~/.config/msime-client/`,
`~/.local/share/msime-client/`, the DMS session state, and any wallpapers.
Some paths may not exist until a feature is used. Restore user data only from
a trusted backup, before starting the corresponding applications, and review
machine-specific monitor settings and absolute paths on the new device.
These directories may contain private data: encrypt backups and do not commit
credentials or learned dictionaries to a public repository. A Git repository
or flake alone does not contain or automatically back up those live changes.

## Project dev shells

`dev` enters a project's dev shell and keeps its profile under
`~/.local/state/nix/project-devshells/<name>`, the same directory
`nix-projects-protect` uses for GC roots. One profile per project means the
environment is built once and reused; stale generations are wiped after each
entry.

```sh
dev                 # dev shell of the project above the current directory
dev pawingo         # dev shell of ~/Projects/pawingo
dev pawingo just run
dev --list          # projects that expose a default devShell
```

The first entry builds the environment once; later entries reuse the same
profile. To keep build caches valid between sessions, a project whose toolchain
writes paths under `TMPDIR` (xmake does) should pin its own cache directory in
the dev shell; Pawingo's `flake.nix` sets `XMAKE_TMPDIR` for that reason, since
`nix develop` hands out a fresh `TMPDIR` on every invocation.

`nix-projects-protect` regenerates a GC root for every project flake under
`~/Projects`; run it after adding a project or changing a flake.

## Fcitx5 and MSIME

WeTypeX is installed alongside MSIME through the locked `wetypex` flake input.
Its theme integration is disabled so it does not take over Fcitx5's shared
candidate-window theme. Existing input-method profiles are not overwritten.
After switching the system, prepare the official runtime as the desktop user:

```sh
# Use a copy of the official archive obtained and accepted by the user:
fcitx5-wetypex-setup --archive /path/to/WeType_2.2.3_657.zip
fcitx5-wetypex-setup --check
```

Alternatively, after reviewing and accepting the upstream license, use
`fcitx5-wetypex-setup --download --accept-upstream-license`. Restart the
desktop session, then add WeTypeX in Fcitx5 Configuration. The runtime and
user data stay in `~/.local/share/fcitx5-wetypex/`; the settings are under
`~/.config/fcitx5/`. They are not included in this repository or flake.

Fcitx5 and its addons are managed by NixOS. The MSIME upstream NixOS module
installs the Fcitx5 plugin, setup command, and provider user units. The input
method group comes from `i18n.inputMethod.fcitx5.settings` in
`modules/input-method.nix`; NixOS writes it to `/etc/xdg/fcitx5/profile`, which
Fcitx5 reads when the user has no profile of their own. Newly installed input
methods may need to be added in Fcitx5 Configuration. General Fcitx5 settings,
learned dictionaries and DMS-generated themes remain user data and are not
reset by this configuration.

MSIME's source revision is pinned in `flake.nix` and all flake inputs are
locked in `flake.lock`. Keep the repository and `/etc/nixos` lock files in
sync: after updating inputs in `/etc/nixos`, copy its `flake.lock` back to this
repository before deploying the repository again. Otherwise deployment can
replace a newer lock with an older one. To upgrade MSIME, deliberately change
the pinned revision and update the lock. Updating nixpkgs can still cause an
MSIME rebuild because the Fcitx5 plugin uses the system's nixpkgs.

After adding the new flake input, update its lock on a machine with network
and Nix daemon access before building:

```sh
cd /etc/nixos
sudo nix flake lock
sudo nixos-rebuild build --flake /etc/nixos#nixos
sudo nixos-rebuild switch --flake /etc/nixos#nixos
```

Log out and back in so Fcitx5 loads the newly built plugin. Then run as the
desktop user (not root):

```sh
msime-linux-setup --download
```

The first setup downloads MSIME's dictionaries into the user's data directory
and creates user runtime state; these are not included in the flake. Back up
MSIME's user configuration and learned data separately. After future system
switches, log out and back in, or run `fcitx5 -rd` from a newly opened terminal.

The DMS theme is generated with SVG panel images. WeChat draws the candidate
window itself with Qt's bundled image readers, which have no SVG support, so it
showed a white panel. `home/dms/fix-fcitx5-theme.sh` rasterises the theme's
`panel.svg` and `highlight.svg` to PNG and rewrites `theme.conf` to use them;
`systemd.user.paths.dms-fcitx5-theme` reruns it whenever DMS regenerates the
theme after a wallpaper colour change. The PNGs live next to the SVGs in
`~/.local/share/fcitx5/themes/dms/` and are not committed.

## Git over SSH

`programs.ssh.settings."github.com"` pins GitHub to IPv4 (`AddressFamily
inet`). With Clash's fake-IP DNS and IPv6 enabled, `github.com` resolves to
both a fake IPv4 and fake IPv6 address. SSH prefers IPv6, where the handshake
completes but the session then stalls, so `git push` hangs until it times out.
The block also fixes the key and a 10-second connect timeout. If pushes hang
again, check whether a different proxy/network re-enabled IPv6 resolution:

```sh
getent ahostsv6 github.com
ssh -T git@github.com
```

## Screen recording

Two independent paths are available:

**Quick toggle (recommended).** `record-screen` wraps `wf-recorder` and is bound
to `Super+Shift+O`: press once to start, press the same shortcut again to stop
and finalise the file. A desktop toast reports start/stop, the duration, and
the file size. Recordings are written to `~/Videos/Recordings/` as
`YYYY-MM-DD_HH-MM-SS.mp4` (H.264, hardware-independent software encoding).
The state file lives in `$XDG_RUNTIME_DIR`, so a crash or reboot leaves nothing
stale behind; a stale state file is detected and ignored automatically.

It also works from a terminal:

```sh
record-screen            # toggle (start, or stop if already recording)
record-screen start      # start, no-op if already recording
record-screen stop       # stop, no-op if not recording
record-screen status     # print the active file, or "idle" (exit 1)
```

Optional environment overrides: `RECORD_DIR` (output directory),
`RECORD_AUDIO=1` (include the default microphone; the file then carries an AAC
track), `RECORD_FRAMERATE` (force a constant framerate instead of the default
damage-driven variable framerate, which keeps idle screens small).

The bind lives in `home/niri/recording.kdl`, which Home Manager manages
outright and includes from `config.kdl`. Niri's own `dms/binds.kdl` is seeded
once and then owned by the user, so keep unrelated binds there.

**OBS Studio.** Installed through `programs.obs-studio` with the `wlrobs`
plugin for wlroots-native capture. On Wayland, OBS captures the screen through
the PipeWire screencast portal provided by Niri's `xdg-desktop-portal`
configuration; pick a Screen Capture source and choose the niri monitor in the
portal dialog. Use OBS when you need scenes, multiple sources, overlays, or
streaming rather than a plain capture.

Note that the machine has no working VA-API encode driver, so both paths encode
with x264 on the CPU. Recording 1080p60 is fine on this CPU; if you need
hardware encoding later, add `intel-media-driver` and switch the codec to
`h264_vaapi`.

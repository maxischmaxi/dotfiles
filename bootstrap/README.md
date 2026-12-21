# Bootstrap

Rebuilds this machine from the repo on a fresh Arch install, and keeps the
repo in step with the machine afterwards.

| File | Purpose |
| --- | --- |
| `bootstrap` | installs and configures everything, step by step |
| `capture` | records what is installed and reports drift against the repo |
| `lib.sh` | shared paths, helpers and the edits to packaged config files |
| `packages/` | package and tool lists |
| `units/` | systemd units that have to be enabled |
| `system/` | files copied to `/` on every machine |
| `hardware/` | files copied to `/` only on the same board and GPU |
| `keys/` | signing key of the ladybird repository |
| `etc-ignore.txt` | files in `/etc` that `capture` does not report |

Both scripts run as the normal user and call `sudo` where needed. Every step
can be repeated; a second run changes nothing.

## New machine

### 1. Install Arch by hand

These parts depend on the disks and are not automated:

- partitions, file systems, `/etc/fstab`
- boot loader and its entry, with these kernel parameters:
  `nowatchdog quiet loglevel=3 zswap.enabled=0 nvme_core.default_ps_max_latency_us=0`
  (same GPU: also `nvidia_drm.modeset=1 nvidia_drm.fbdev=1`)
- `pacstrap` with at least `base linux linux-firmware base-devel git sudo networkmanager`
- hostname, root password
- user `max` with uid 1000 in the group `wheel`, and `wheel` allowed in sudoers.
  Units and config files contain `/home/max`, so the name matters.
- a working network connection

### 2. Clone and run

```bash
git clone https://github.com/maxischmaxi/dotfiles ~/dotfiles
~/dotfiles/bootstrap/bootstrap all
```

The repo has to live in `~/dotfiles`. `all` runs these steps in order:

| Step | What it does |
| --- | --- |
| `pacman` | `pacman.conf` options, multilib, ladybird repository and key, full upgrade |
| `packages` | everything in `packages/pacman.txt`, plus `optdeps.txt` as dependencies |
| `dotfiles` | `stow .`; plain files in the way move to `~/.dotfiles-backup/<time>`; zsh and tmux plugins |
| `aur` | builds `yay` if missing, then `packages/aur.txt` |
| `system` | copies `system/`, edits packaged config files, locale, time zone, resolved, groups, login shell, enables `units/system.txt` |
| `ollama` | official installer; the service stays off and is started on demand by `ollama-proxy.socket` |
| `tools` | rustup toolchains, cargo, go, uv, pipx, node (nvm) with global npm packages, claude code |
| `editor` | clones neovim to `~/neovim`, builds it, installs to `/usr/local` |
| `user-units` | enables `units/user.txt` |
| `check` | reports missing commands, units, kernel parameters, secrets and drift |

Single steps: `bootstrap system user-units`. Dry run: `bootstrap -n all`.
Set `BOOTSTRAP_NOCONFIRM=1` to skip the pacman and yay questions.

### 3. Hardware step

Only for the MSI MAG X870E Tomahawk with the RTX 5070:

```bash
~/dotfiles/bootstrap/bootstrap hardware
```

It installs `packages/hardware.txt` (nvidia-open, fan control), copies
`hardware/`, sets `-march=znver4` in `makepkg.conf`, adds the nvidia modules
to the initramfs and enables `units/hardware.txt`. On other hardware read the
files in `hardware/` first and pick what still applies.

### 4. Restore what is not in the repo

The repo is public, so nothing secret is in it. Restore from the backup
(`documents-backup restore`, or from the old disk):

| Path | Content |
| --- | --- |
| `~/.ssh` | keys, also the one for the backup server |
| `~/.gnupg` | gpg keys |
| `~/.aws`, `~/.config/gh` | cloud and GitHub logins (or log in again) |
| `~/.config/documents-backup/{env,password}` | restic repository and password; without the password the backup is lost |
| `~/dotfiles/ac/.env` | API keys of the `ac` tool, mode 600 |
| `~/.local/share/fonts` | LigaSFMono, the terminal font |
| `~/claude/*` | claude profiles: logins, memory, sessions |
| `~/Documents` | the backed-up data itself |

`documents-backup.timer` is enabled only once the password file exists, so
run `bootstrap user-units` again after restoring.

The backup cannot be opened without the restic password and the ssh key, so
`~/dotfiles/key-escrow push` keeps an encrypted copy of `~/.ssh`, `~/.gnupg`,
`~/.config/documents-backup` and `ac/.env` on the musicschool server (not
the one that holds the backup). Run it again whenever a key changes.

Getting them back on a machine that has no ssh key yet:

1. log in to the Hetzner cloud console, open the server `musicschool` and
   add a fresh ssh key (or reset the root password and use the web console)
2. `~/dotfiles/key-escrow restore`, enter the passphrase
3. move the parts from `~/key-escrow-restore` to their place in `~`

The passphrase is stored nowhere. Without it the copy cannot be opened.

### 5. Finish

- reboot, log in through greetd
- start `nvim` once: plugins, parsers and mason tools install themselves
- `tmux`: `prefix + I` if the plugins did not install
- binaries installed by hand are listed in
  `~/Documents/system-state/local-bin.txt`; reinstall what is still needed
- `bootstrap check` until it is quiet

## Keeping the repo current

```bash
~/dotfiles/bootstrap/capture
```

rewrites the generated lists, then prints the drift between machine and repo:

- packages, tools and units that are installed but not listed, or the other way round
- files in `system/` and `hardware/` that differ from the machine
- files in `/etc` that are new or changed and not in the repo yet

Fix drift by committing the changed lists, by copying a new `/etc` file into
`system/`, or by adding it to `etc-ignore.txt` when it should stay local.
`capture --check` only reports and exits with 1 when there is drift.

A pacman hook (`system/etc/pacman.d/hooks/zz-dotfiles-packages.hook`) runs
`capture --packages` after every install or removal and prints the packages
that are missing from the lists, as a reminder. It never changes the repo.

### Lists

| File | Maintained | Content |
| --- | --- | --- |
| `pacman.txt`, `aur.txt` | generated | explicitly installed packages |
| `optdeps.txt` | generated | packages installed as dependency that nothing requires |
| `cargo.txt`, `go.txt`, `npm.txt`, `pipx.txt`, `node.txt` | generated | language tools |
| `uv.txt` | by hand | uv tools with their install arguments |
| `hardware.txt` | by hand | packages for this board and GPU, kept out of the generated lists |
| `ignore.txt` | by hand | installed here, not wanted on a new machine |
| `units/*.txt` | by hand | enabled units; `capture` reports differences |

### Edits to packaged files

Files such as `/etc/pacman.conf` or `/etc/makepkg.conf` belong to a package
and change with updates, so they are not copied. `lib.sh` holds one line per
edit: the file, a pattern that matches once the edit is in place, and the
`sed` program that applies it. `bootstrap` applies them, `capture` checks them.

## State in the backup

`system-state.timer` runs `capture --state-only` once a day. It writes
`~/Documents/system-state`, which is part of the restic backup:

- the package and tool lists, also with exact versions
- enabled units, kernel command line, disks, hardware summary
- `local-bin.txt`: what is in `~/.local/bin`
- `drift.txt`: the drift report of that day

So even an uncommitted change on the machine can be looked up after a disk
failure.

## Disk monitoring

`smartd` checks every disk (`system/etc/smartd.conf`): health, error
counters and self-test log, temperature warning at 70 °C and critical at
80 °C. A problem is written to the journal and shown as a desktop
notification by `/usr/local/bin/smartd-notify`, repeated daily while it lasts.

```bash
sudo smartctl -a /dev/nvme0n1          # full report of one disk
journalctl -u smartd -b                # what smartd saw since boot
```

## Testing changes to the scripts

`BOOTSTRAP_ROOT=/some/dir bootstrap system` writes below that directory
instead of `/` and never calls sudo. Fill the directory with pristine copies
of the packaged files first.

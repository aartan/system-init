# system-init

An opinionated init script for setting up a development workstation on Fedora
Linux, macOS, or Ubuntu on WSL2.

It installs development tools and desktop applications, configures the shell,
manages dotfiles, and verifies the result. Existing files are backed up before
being replaced, and every action can be previewed with `--dry-run`.

**Supported platforms**

- Fedora Linux 43 or newer (`x86_64` or `aarch64`)
- macOS 27 or newer on Apple Silicon (`arm64`) only
- Ubuntu 24.04 or newer on WSL2 (`x86_64` or `aarch64`), terminal setup only

## Requirements

Fedora:

- Fedora Workstation
- An interactive terminal for `sudo`
- Network access for DNF, Flatpak, and pinned downloads

macOS:

- macOS 27 on Apple Silicon
- An interactive terminal for the profile and Git identity prompts, plus the
  one-time Homebrew/Bash confirmation if prerequisites are missing
- Network access for Homebrew, mise, and pinned downloads
- Homebrew at `/opt/homebrew`; it is installed automatically when missing

Ubuntu on WSL2:

- WSL2 with an Ubuntu 24.04+ distribution
- Windows Terminal (recommended) and WSL interop enabled for automatic font
  installation; the font can also be installed manually on Windows
- Network access for apt and pinned downloads

The Ubuntu platform currently manages the terminal workstation path only:
`core`, `fonts`, and `terminal`. The extended profile and development, editor,
container, database, browser, productivity, and virtualization modules are not
available there yet. See [Ubuntu on WSL2](docs/ubuntu-wsl.md).

system-init does not install Firefox on macOS. See
[macOS details](docs/macos.md).

## Quick start

Fedora:

```bash
git clone <repository-url>
cd system-init
./install.sh --dry-run
./install.sh
./scripts/doctor.sh
```

macOS:

```bash
git clone <repository-url>
cd system-init
./install.sh --dry-run
./install.sh
./scripts/doctor.sh
```

Ubuntu on WSL2:

```bash
git clone <repository-url>
cd system-init
./install.sh --dry-run
./install.sh
./scripts/doctor.sh
```

Use `--profile extended` for the full workstation set on Fedora and macOS.
Ubuntu on WSL2 supports the `core` profile (terminal setup) only.

## Profiles

| Profile | Contents |
|---|---|
| `core` | CLI tools, shell, fonts, editors, containers, databases, runtimes, and required packages |
| `extended` | Everything in core, plus browsers, productivity apps, virtualization, and optional desktop applications |

On Fedora and macOS an interactive run prompts for a profile and defaults to
`core`; non-interactive runs also use `core`. Use `--profile extended` for the
full workstation set. On Ubuntu on WSL2 the `core` profile resolves to the
terminal setup (`core`, `fonts`, and `terminal`), and the extended profile is
rejected.

You can also select a profile directly:

```bash
./install.sh --profile core
./install.sh --profile extended
```

Profile membership is defined in `config/profiles.conf`.

## Commands

| Command | Description |
|---|---|
| `./install.sh` | Install and prompt for a profile |
| `./install.sh --list` | List available modules and package counts |
| `./install.sh --dry-run` | Preview installation changes |
| `./install.sh --module NAME` | Install selected modules |
| `./install.sh --no-dotfiles` | Skip dotfile setup |
| `./install.sh --yes` | Skip the one-time macOS Homebrew/Bash bootstrap confirmation |
| `./install.sh --non-interactive` | Never prompt; implies `--yes`, defaults to `core`, and uses environment/global Git identity |
| `./scripts/update.sh` | Update packages and runtimes |
| `./scripts/doctor.sh` | Check the installation |
| `./scripts/backup.sh` | Back up managed dotfiles |
| `./scripts/restore.sh` | Restore a backup |
| `./uninstall.sh` | Remove managed dotfile links |

## Customization

- Add Fedora packages in `modules/<name>/packages.fedora`.
- Add Ubuntu packages in `modules/<name>/packages.ubuntu`.
- Add macOS formulae and casks in `modules/<name>/packages.macos`.
- Add modules in `config/modules.conf` and configure profile membership in
  `config/profiles.conf`.
- Change pinned versions in `config/pins.conf`, `config/runtimes.conf`, and
  `config/runtimes.macos.conf`.
- Manage dotfiles through `dotfiles/manifest.tsv`.
- Configure database, virtualization, and Podman machine behavior in
  `config/settings.conf`.

The extended profile installs optional desktop applications automatically.
Direct `--module` installations use `INSTALL_OPTIONAL_APPS` to control them.

See [customization](docs/customization.md), [macOS details](docs/macos.md),
[Ubuntu on WSL2](docs/ubuntu-wsl.md), and
[troubleshooting](docs/troubleshooting.md) for more details.

## After installation

On every supported platform the installer prompts for your Git/GitHub identity:
the name and email used for commits. They are stored in `~/.gitconfig.local`
and included by the managed `.gitconfig`.

Fedora offers to restart at the end of an interactive run. If you skip it, log
out and back in for changes to your login shell, fonts, and session environment
to take effect. macOS has used `/bin/zsh` as the default login shell since
Catalina, so macOS 27+ already does. It does not prompt for a restart; open a
new terminal to load the shell configuration and fonts. Ubuntu on WSL2 does not
prompt for a restart; open a new Windows Terminal tab, then select
`JetBrainsMono Nerd Font` in that profile's settings.

For non-interactive installs, provide the identity through the environment:

```bash
DEV_SETUP_GIT_NAME="Your Name" \
DEV_SETUP_GIT_EMAIL="you@example.com" \
./install.sh --profile core --non-interactive
```

You can also configure it manually:

```bash
git config --file ~/.gitconfig.local user.name "Your Name"
git config --file ~/.gitconfig.local user.email "you@example.com"
```

## Re-running the installer

`./install.sh` is safe to run repeatedly on all supported platforms. It skips
packages, applications, services, dotfiles, fonts, runtimes, and shell
components that are already installed and current, and retries components that
failed previously.
A second run with no changes does not create a new dotfile backup snapshot.

Changing profiles is additive: moving from `extended` to `core` does not remove
packages. Use `./uninstall.sh --packages` for explicit removal.

## Tests

```bash
./tests/macos.sh        # macOS arm64 suite
./tests/portability.sh  # shared helper and manifest checks (all platforms)
./tests/security.sh     # Fedora security regression suite
```

## License

MIT. See [LICENSE](LICENSE).

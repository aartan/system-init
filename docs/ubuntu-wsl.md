# Ubuntu on WSL2

system-init supports Ubuntu 24.04 or newer running inside WSL2. This platform
currently manages the terminal workstation path only:

- the `core` module: apt base packages, Git, Git LFS, certificates, a compiler
  toolchain, fontconfig, and Neovim;
- the `fonts` module: pinned JetBrainsMono Nerd Font, installed inside WSL and
  for the current Windows user when WSL interop is available;
- the `terminal` module: zsh, Oh My Zsh, Powerlevel10k, shell plugins, tmux,
  fzf, ripgrep, fd, bat, eza, btop, and netcat.

The development, editors, containers, databases, browsers, productivity, and
virtualization modules are not supported on Ubuntu yet. The extended profile is
rejected with a clear error.

Alacritty is not installed inside WSL2 because Windows Terminal is the
supported terminal host. The managed `alacritty.toml` is still linked for users
who run a Linux GUI terminal through WSLg.

## Requirements

- Windows 10/11 with WSL2 and an Ubuntu 24.04+ distribution.
- Windows Terminal is recommended.
- WSL interop enabled for automatic Windows font installation. The installer
  still works without it and prints manual font instructions.
- Network access for apt and the pinned Nerd Font download.
- An interactive terminal for `sudo` and the Git identity prompt.

## Quick start

From the Ubuntu shell in Windows Terminal:

```bash
git clone <repository-url>
cd system-init
./install.sh --dry-run
./install.sh
./scripts/doctor.sh
```

An interactive run prompts for the profile. Only `core` is offered; on Ubuntu
it resolves to `core`, `fonts`, and `terminal`:

```bash
./install.sh --profile core
./install.sh --module terminal
```

`./install.sh --list` shows the supported modules for the current platform.

## Why zsh?

The Fedora and macOS setup uses zsh with Oh My Zsh and Powerlevel10k. Ubuntu
reuses the same `.zshrc`, `.p10k.zsh`, plugins, and prompt configuration. The
installer installs zsh from apt and changes the login shell for the current
user. `bash` remains available and is never modified.

## Windows Terminal font

The Nerd Font is required for Powerlevel10k icons and eza icons. The installer:

1. verifies and installs the pinned font into
   `~/.local/share/fonts/JetBrainsMono` inside WSL;
2. copies the verified font files into the current Windows user's
   `%LOCALAPPDATA%\Microsoft\Windows\Fonts` directory;
3. registers each font under
   `HKCU\Software\Microsoft\Windows NT\CurrentVersion\Fonts`.

Then:

1. Fully close and reopen Windows Terminal so it reloads the font cache.
2. Open the Ubuntu profile settings.
3. Set **Font face** to `JetBrainsMono Nerd Font`.
4. Keep the profile command as the default `wsl.exe -d <distro>` so it starts
   the login shell.

A minimal Windows Terminal profile fragment:

```json
{
  "name": "Ubuntu-26.04",
  "commandline": "wsl.exe -d Ubuntu-26.04",
  "font": {
    "face": "JetBrainsMono Nerd Font"
  }
}
```

If automatic font installation was skipped, install it manually from Windows:

```bash
explorer.exe "$(wslpath -w ~/.local/share/fonts/JetBrainsMono)"
```

Select the `.ttf` files, right-click, and choose **Install** (current user).
Reopen Windows Terminal afterwards.

## Login shell

The installer runs `sudo chsh -s /usr/bin/zsh <user>`. Open a new Windows
Terminal tab to start a fresh login shell, or run:

```bash
exec zsh
```

Windows Terminal keeps the distro's default shell. If the profile was
customized to run `bash` explicitly, remove that command override.

## Updates and uninstall

```bash
./scripts/update.sh
./scripts/doctor.sh
./uninstall.sh --dry-run
./uninstall.sh
```

`update.sh` runs `apt-get update` and `apt-get upgrade`, updates the repository
checkout, and skips mise because the development module is unavailable on
Ubuntu. `uninstall.sh --packages` removes non-protected apt packages declared by
the supported modules. Managed dotfiles, backups, Oh My Zsh, fonts, and user
files follow the same behavior as the other platforms. The uninstaller does not
delete fonts from the Windows user font directory or the Windows registry; if
you want to remove them, delete the `JetBrainsMonoNerdFont-*.ttf` files from
`%LOCALAPPDATA%\Microsoft\Windows\Fonts` and the matching registry values under
`HKCU\Software\Microsoft\Windows NT\CurrentVersion\Fonts`.

## Notes and limitations

- WSL2 does not need a reboot. A new terminal tab is enough for shell changes.
- Do not run the installer as root; `sudo` is requested only for package and
  login-shell changes.
- Windows paths are not modified except for the current user's font directory
  and font registry entries.
- If WSL interop is disabled, the Windows font integration is skipped with a
  warning. Set `interop.enabled=true` in `/etc/wsl.conf` (or remove
  `interop.enabled=false`) and restart WSL with `wsl.exe --shutdown` from
  PowerShell.
- Ubuntu on native hardware is not supported yet; the platform adapter checks
  for WSL2.

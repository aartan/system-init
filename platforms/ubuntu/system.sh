#!/usr/bin/env bash
# Ubuntu on WSL2 system integration helpers.
# shellcheck shell=bash

# Windows interop is resolved through absolute paths because the installer
# restricts PATH to Linux system directories. Never trust PATH for cmd.exe,
# reg.exe, or PowerShell.
WSL_WINDOWS_FONTS_DIR=""
WSL_WINDOWS_FONTS_DIR_WIN=""

wsl_windows_system32() {
  local path

  have_command wslpath || return 1
  path="$(wslpath -u 'C:\Windows\System32' 2>/dev/null)" || return 1
  [[ -n "$path" && -d "$path" ]] || return 1
  printf '%s\n' "$path"
}

wsl_windows_command() {
  local name="$1"
  local system32="$2"

  case "$name" in
    cmd) printf '%s\n' "$system32/cmd.exe" ;;
    reg) printf '%s\n' "$system32/reg.exe" ;;
    *) return 1 ;;
  esac
}

wsl_windows_fonts_resolve() {
  local system32 cmd localappdata win_dir linux_dir

  WSL_WINDOWS_FONTS_DIR=""
  WSL_WINDOWS_FONTS_DIR_WIN=""

  system32="$(wsl_windows_system32)" || return 1
  cmd="$(wsl_windows_command cmd "$system32")" || return 1
  [[ -f "$cmd" && -x "$cmd" && ! -L "$cmd" ]] || return 1

  # Run from System32 so cmd.exe does not warn about a UNC working directory.
  localappdata="$( (cd "$system32" && "$cmd" /d /c 'echo %LOCALAPPDATA%' 2>/dev/null) \
    | tr -d '\r' | tail -n 1)"
  [[ "$localappdata" =~ ^[A-Za-z]:\\ ]] || return 1

  win_dir="$localappdata\\Microsoft\\Windows\\Fonts"
  linux_dir="$(wslpath -u "$win_dir" 2>/dev/null)" || return 1
  [[ -n "$linux_dir" && "$linux_dir" == /* ]] || return 1

  WSL_WINDOWS_FONTS_DIR="$linux_dir"
  WSL_WINDOWS_FONTS_DIR_WIN="$win_dir"
  return 0
}

wsl_windows_registry_fonts_key() {
  printf '%s\n' 'HKCU\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
}

# Best-effort Windows Terminal integration: install the verified Nerd Font
# files into the current Windows user's font directory and register them in
# HKCU. This requires WSL interop and is skipped when it is unavailable.
fonts_windows_install() {
  local system32 reg key source name target win_target backup
  local family style label sha target_sha

  if ! wsl_windows_fonts_resolve; then
    log_warn "Windows interop is unavailable; the Nerd Font was installed in WSL only."
    log_warn "Install it on Windows and select 'JetBrainsMono Nerd Font' in Windows Terminal."
    return 1
  fi

  system32="$(wsl_windows_system32)" || return 1
  reg="$(wsl_windows_command reg "$system32")" || return 1
  [[ -f "$reg" && -x "$reg" && ! -L "$reg" ]] || {
    log_warn "Could not locate reg.exe; install the Nerd Font on Windows manually."
    return 1
  }
  key="$(wsl_windows_registry_fonts_key)"

  if [[ "$DRY_RUN" == "1" ]]; then
    log_dry "install JetBrainsMono Nerd Font into the Windows user font directory and register it in HKCU"
    return 0
  fi

  mkdir -p -- "$WSL_WINDOWS_FONTS_DIR" || {
    log_warn "Could not create the Windows user font directory: $WSL_WINDOWS_FONTS_DIR"
    return 1
  }

  # Only the primary "JetBrainsMono Nerd Font" family is needed by Windows
  # Terminal. The NL, Mono, and Propo variants would add ~190 MB to the
  # Windows font directory without being selected by the documented profile.
  local installed=0
  for source in "$FONT_DIR"/JetBrainsMonoNerdFont-*.ttf; do
    [[ -f "$source" ]] || continue
    name="$(basename -- "$source")"
    target="$WSL_WINDOWS_FONTS_DIR/$name"
    win_target="$WSL_WINDOWS_FONTS_DIR_WIN\\$name"
    sha="$(file_sha256 "$source" 2>/dev/null || true)"
    [[ -n "$sha" ]] || return 1

    if [[ -L "$target" ]]; then
      log_warn "Refusing to replace a symlinked Windows font file: $target"
      return 1
    fi
    if [[ -e "$target" && ! -f "$target" ]]; then
      log_warn "Refusing to replace an unsafe Windows font path: $target"
      return 1
    fi

    target_sha="$(file_sha256 "$target" 2>/dev/null || true)"
    if [[ -e "$target" && "$target_sha" != "$sha" ]]; then
      backup="$target.system-init-backup-$(now_timestamp)"
      if ! mv -- "$target" "$backup"; then
        log_warn "Could not move the existing Windows font aside: $target"
        return 1
      fi
      log_info "Backed up the previous Windows font to: $backup"
      target_sha=""
    fi

    if [[ ! -e "$target" ]]; then
      if ! cp -- "$source" "$target"; then
        log_warn "Could not copy the Windows font: $target"
        return 1
      fi
    fi
    if [[ "$(file_sha256 "$target" 2>/dev/null || true)" != "$sha" ]]; then
      log_warn "Windows font copy failed verification: $target"
      return 1
    fi

    family="$(fc-scan --format '%{family[0]}' "$source" 2>/dev/null | head -n 1)"
    style="$(fc-scan --format '%{style[0]}' "$source" 2>/dev/null | head -n 1)"
    [[ -n "$family" ]] || family="JetBrainsMono Nerd Font"
    if [[ -z "$style" || "$style" == "Regular" ]]; then
      label="$family (TrueType)"
    else
      label="$family $style (TrueType)"
    fi

    if ! "$reg" add "$key" /v "$label" /t REG_SZ /d "$win_target" /f >/dev/null 2>&1; then
      log_warn "Could not register the Windows font in HKCU: $label"
      return 1
    fi
    installed=$((installed + 1))
  done

  if (( installed == 0 )); then
    log_warn "No Nerd Font files were available for the Windows font directory."
    return 1
  fi

  log_success "Installed $installed Nerd Font file(s) for the Windows user."
  log_info "Restart Windows Terminal, then select 'JetBrainsMono Nerd Font' for this profile."
}

fonts_windows_verify() {
  local system32 reg key output

  wsl_windows_fonts_resolve || return 1
  [[ -f "$WSL_WINDOWS_FONTS_DIR/JetBrainsMonoNerdFont-Regular.ttf" ]] || return 1
  [[ "$(file_sha256 "$WSL_WINDOWS_FONTS_DIR/JetBrainsMonoNerdFont-Regular.ttf" 2>/dev/null || true)" \
    == "$NERD_FONTS_FONT_SHA256" ]] || return 1

  system32="$(wsl_windows_system32)" || return 1
  reg="$(wsl_windows_command reg "$system32")" || return 1
  key="$(wsl_windows_registry_fonts_key)"
  output="$("$reg" query "$key" 2>/dev/null || true)"
  grep -Fq "JetBrainsMonoNerdFont-Regular.ttf" <<<"$output"
}

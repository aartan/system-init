#!/usr/bin/env bash
# apt package adapter.
# shellcheck shell=bash

if [[ -n "${DEV_SETUP_APT_SOURCED:-}" ]]; then
  return 0
fi
DEV_SETUP_APT_SOURCED=1

apt_package_installed() {
  dpkg-query -W -f='${Status}' -- "$1" 2>/dev/null | grep -qx 'install ok installed'
}

apt_install() {
  local -a missing=()
  local package

  for package in "$@"; do
    if ! package_name_is_valid "$package"; then
      log_error "Refusing invalid apt package name: $package"
      return 1
    fi
    if apt_package_installed "$package"; then
      log_debug "apt package already installed: $package"
    else
      missing+=("$package")
    fi
  done

  if (( ${#missing[@]} == 0 )); then
    log_debug "All requested apt packages are already installed."
    return 0
  fi

  if [[ "$DRY_RUN" == "1" ]]; then
    log_dry "sudo apt-get install -y --no-install-recommends -- ${missing[*]}"
    return 0
  fi

  run_sudo env DEBIAN_FRONTEND=noninteractive \
    apt-get install -y --no-install-recommends -- "${missing[@]}"
}

apt_remove() {
  local package
  for package in "$@"; do
    if ! package_name_is_valid "$package"; then
      log_error "Refusing invalid apt package name: $package"
      return 1
    fi
  done

  if [[ "$DRY_RUN" == "1" ]]; then
    log_dry "sudo apt-get purge -y -- $*"
    return 0
  fi
  run_sudo env DEBIAN_FRONTEND=noninteractive apt-get purge -y -- "$@"
}

apt_update() {
  if [[ "$DRY_RUN" == "1" ]]; then
    log_dry "sudo apt-get update"
    return 0
  fi
  run_sudo apt-get update
}

apt_upgrade() {
  if [[ "$DRY_RUN" == "1" ]]; then
    log_dry "sudo apt-get update && sudo apt-get upgrade -y"
    return 0
  fi
  run_sudo apt-get update || return 1
  run_sudo env DEBIAN_FRONTEND=noninteractive apt-get upgrade -y
}

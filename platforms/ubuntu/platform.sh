#!/usr/bin/env bash
# Ubuntu on WSL2 platform adapter.
# shellcheck shell=bash

ubuntu_wsl_detected() {
  if [[ -n "${WSL_DISTRO_NAME:-}" ]]; then
    return 0
  fi
  [[ -r /proc/sys/kernel/osrelease ]] \
    && grep -qi microsoft /proc/sys/kernel/osrelease 2>/dev/null
}

ubuntu_version_supported() {
  local version="${UBUNTU_VERSION:-}"

  [[ -n "$version" ]] || return 1
  if have_command dpkg; then
    dpkg --compare-versions "$version" ge "$UBUNTU_MIN_VERSION"
    return
  fi

  # Fallback for the unlikely case where dpkg is unavailable: compare the
  # numeric major/minor components.
  local version_major version_minor minimum_major minimum_minor
  version_major="${version%%.*}"
  version_minor="${version#*.}"
  version_minor="${version_minor%%.*}"
  minimum_major="${UBUNTU_MIN_VERSION%%.*}"
  minimum_minor="${UBUNTU_MIN_VERSION#*.}"
  minimum_minor="${minimum_minor%%.*}"
  [[ "$version_major" =~ ^[0-9]+$ && "$version_minor" =~ ^[0-9]+$ ]] || return 1
  (( version_major > minimum_major \
    || (version_major == minimum_major && version_minor >= minimum_minor) ))
}

platform_specific_validate() {
  local failed=0

  if [[ "$(uname -s)" != "Linux" ]]; then
    record_failure "The Ubuntu adapter was loaded on a non-Linux system."
    return 1
  fi

  if [[ -z "$UBUNTU_VERSION" ]]; then
    record_failure "Could not determine the Ubuntu release."
    failed=1
  elif ! ubuntu_version_supported; then
    record_failure "Ubuntu $UBUNTU_VERSION is too old; Ubuntu $UBUNTU_MIN_VERSION or newer is required."
    failed=1
  fi

  if ! ubuntu_wsl_detected; then
    record_failure "Ubuntu support is currently limited to WSL2. Native Ubuntu is not supported yet."
    failed=1
  fi

  if ! platform_arch_supported; then
    record_failure "Unsupported architecture: $PLATFORM_ARCH (x86_64 or aarch64 required)."
    failed=1
  fi

  return "$failed"
}

platform_specific_preflight() {
  local failed=0

  if ! have_command apt-get; then
    record_failure "apt-get is required on Ubuntu."
    failed=1
  fi
  if ! have_command dpkg; then
    record_failure "dpkg is required on Ubuntu."
    failed=1
  fi
  if ! have_command wslpath; then
    record_warning "wslpath is missing; Windows font integration will be skipped."
  fi

  return "$failed"
}

platform_specific_init() {
  log_info "Refreshing Ubuntu package lists..."
  if ! apt_update; then
    record_warning "apt-get update failed; using the existing package lists."
  fi
  return 0
}

platform_specific_post_install() {
  return 0
}

#!/usr/bin/env bash
# Xkaliber Linux Setup Toolkit
# Experimental maintained rewrite. Review before running.
set -Eeuo pipefail

SCRIPT_NAME="Xkaliber Linux Setup Toolkit"

die() { printf 'Error: %s\n' "$*" >&2; exit 1; }
note() { printf '\n[+] %s\n' "$*"; }
warn() { printf '\n[!] %s\n' "$*" >&2; }

[[ "${EUID}" -eq 0 ]] && die "Run as a regular user; the script requests sudo only when required."
command -v apt-get >/dev/null 2>&1 || die "APT was not found. This script supports Debian-family systems only."
[[ -r /etc/os-release ]] || die "Cannot identify this operating system."
. /etc/os-release
case "${ID:-}" in
  debian|ubuntu|linuxmint|kali) ;;
  *) warn "Untested distribution: ${PRETTY_NAME:-unknown}. Continuing only because APT is available." ;;
esac

SUDO=(sudo)
command -v sudo >/dev/null 2>&1 || die "sudo is required."
sudo -v

confirm() {
  local answer
  read -r -p "$1 [y/N] " answer
  [[ "$answer" =~ ^([yY]|[yY][eE][sS])$ ]]
}

apt_update() { sudo apt-get update; }
apt_install() {
  (("${#@}" > 0)) || return 0
  sudo apt-get install -y "$@"
}

show_system() {
  note "System information"
  printf 'Distribution: %s\n' "${PRETTY_NAME:-unknown}"
  printf 'Kernel:       %s\n' "$(uname -r)"
  printf 'Architecture: %s\n' "$(dpkg --print-architecture)"
  if command -v lspci >/dev/null 2>&1; then
    printf '\nGraphics devices:\n'
    lspci -nnk | grep -EA3 -i 'VGA compatible controller|3D controller|Display controller' || true
  else
    echo "lspci is not installed."
  fi
}

install_dependencies() {
  note "Installing common development and troubleshooting dependencies"
  apt_update
  apt_install ca-certificates curl wget git gnupg lsb-release pciutils     build-essential cmake pkg-config python3 python3-venv python3-pip     software-properties-common
}

setup_dns_cache() {
  note "Configuring a localhost-only dnsmasq cache"
  apt_update
  apt_install dnsmasq
  sudo install -d -m 0755 /etc/dnsmasq.d
  sudo tee /etc/dnsmasq.d/xkaliber-cache.conf >/dev/null <<'EOF'
# Xkaliber-managed local DNS cache. Bound to loopback; not a LAN DNS server.
listen-address=127.0.0.1
bind-interfaces
cache-size=10000
no-resolv
server=1.1.1.1
server=9.9.9.9
EOF
  sudo systemctl enable --now dnsmasq
  note "dnsmasq is configured to listen only on 127.0.0.1."
  warn "This does not change the system's resolver. Configure that separately if desired."
}

enable_zram() {
  note "Installing systemd zram generator"
  apt_update
  apt_install systemd-zram-generator
  warn "Review your distribution's zram-generator defaults and reboot to activate."
}

setup_containers() {
  note "Installing Docker and Distrobox from distribution repositories"
  apt_update
  apt_install docker.io distrobox
  sudo systemctl enable --now docker
  warn "Adding a user to the docker group grants root-equivalent control."
  if confirm "Add the current user ($SUDO_USER) to the docker group?"; then
    [[ -n "${SUDO_USER:-}" ]] || die "Cannot determine the invoking user."
    sudo usermod -aG docker "$SUDO_USER"
    echo "Log out and back in for group membership to take effect."
  fi
}

install_waydroid() {
  note "Waydroid installation"
  warn "Waydroid support depends on kernel features, graphics stack, and distribution release."
  echo "This option installs Waydroid only if it is available in the currently configured APT repositories."
  apt_update
  if apt-cache show waydroid >/dev/null 2>&1; then
    apt_install waydroid
    sudo systemctl enable --now waydroid-container
  else
    warn "Waydroid was not found in configured repositories. Consult https://docs.waydro.id/ for current instructions."
  fi
}

install_gnome() {
  note "Installing GNOME desktop"
  apt_update
  apt_install gnome
}

install_plasma_mobile() {
  note "Installing Plasma Mobile (availability varies by release)"
  apt_update
  apt_install plasma-mobile
}

install_steam() {
  note "Installing Steam from configured distribution repositories"
  sudo dpkg --add-architecture i386
  apt_update
  apt_install steam
}

graphics_info() {
  note "GPU detection and graphics package guidance"
  apt_install pciutils
  local devices
  devices="$(lspci -nn | grep -Ei 'VGA compatible controller|3D controller|Display controller' || true)"
  printf '%s\n' "${devices:-No PCI graphics controller was detected.}"
  echo
  lspci -nnk | grep -EA3 -i 'VGA compatible controller|3D controller|Display controller' || true

  if printf '%s' "$devices" | grep -qiE 'AMD|ATI|\[1002:'; then
    note "AMD GPU detected; installing Mesa userspace components where available"
    sudo dpkg --add-architecture i386
    apt_update
    apt_install mesa-vulkan-drivers libgl1-mesa-dri mesa-vulkan-drivers:i386 libgl1-mesa-dri:i386 ||       warn "Some Mesa package names are unavailable on this release."
    if [[ "${ID:-}" == debian || "${ID:-}" == kali ]]; then
      apt_install firmware-amd-graphics || warn "firmware-amd-graphics unavailable; check your release's firmware repository configuration."
    else
      apt_install linux-firmware || warn "linux-firmware unavailable."
    fi
  fi

  if printf '%s' "$devices" | grep -qiE 'NVIDIA|\[10de:'; then
    note "NVIDIA GPU detected"
    case "${ID:-}" in
      ubuntu|linuxmint)
        if command -v ubuntu-drivers >/dev/null 2>&1; then
          ubuntu-drivers devices || true
          if confirm "Install the distribution-recommended NVIDIA driver?"; then
            sudo ubuntu-drivers autoinstall
          fi
        else
          warn "ubuntu-drivers is unavailable. Use the distribution's Driver Manager or official documentation."
        fi
        ;;
      debian|kali)
        warn "Check that the correct non-free repository components are enabled for your release."
        if apt-cache show nvidia-driver >/dev/null 2>&1 && confirm "Install the distribution-packaged nvidia-driver?"; then
          apt_install nvidia-driver
        else
          warn "NVIDIA driver package not installed."
        fi
        ;;
      *)
        warn "No automated NVIDIA installation path is configured for this distribution."
        ;;
    esac
  fi
  warn "No kernel modules are blacklisted, no initramfs is rebuilt, and no CUDA toolkit is installed by this option."
}

install_snap() {
  note "Installing snapd"
  apt_update
  apt_install snapd
  sudo systemctl enable --now snapd.socket
  echo "Sign out/in or reboot if snap commands are not yet available."
}

install_cubic() {
  [[ "${ID:-}" == ubuntu || "${ID:-}" == linuxmint ]] || {
    warn "Cubic is intended for supported Ubuntu-family releases; this option is disabled here."
    return
  }
  note "Cubic installation"
  warn "Third-party PPAs are release-specific. Confirm the PPA supports ${VERSION_CODENAME:-this release} before adding it."
  if confirm "Add the Cubic PPA and install Cubic?"; then
    sudo add-apt-repository ppa:cubic-wizard/release
    apt_update
    apt_install --no-install-recommends cubic
  fi
}

menu() {
  cat <<'EOF'

========================================
       Xkaliber Linux Setup Toolkit
========================================
 1. Install common dependencies
 2. Configure localhost DNS cache
 3. Install ZRAM generator
 4. Install Docker and Distrobox
 5. Install Waydroid (if in repositories)
 6. Install GNOME
 7. Install Plasma Mobile
 8. Install Steam
 9. Detect GPU / install available graphics packages
10. Install Snap
11. Install Cubic (Ubuntu-family only)
12. Show system information
 0. Exit
EOF
}

while true; do
  menu
  read -r -p "Select an option: " choice
  case "$choice" in
    1) install_dependencies ;;
    2) setup_dns_cache ;;
    3) enable_zram ;;
    4) setup_containers ;;
    5) install_waydroid ;;
    6) install_gnome ;;
    7) install_plasma_mobile ;;
    8) install_steam ;;
    9) graphics_info ;;
    10) install_snap ;;
    11) install_cubic ;;
    12) show_system ;;
    0) echo "Exiting."; exit 0 ;;
    *) warn "Invalid selection." ;;
  esac
done

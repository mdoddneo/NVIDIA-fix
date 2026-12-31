# Xkaliber Linux Setup Toolkit

A maintained, safety-focused rewrite of the original Xkaliber installation script.

## Status

**Experimental — not certified or tested across every supported distribution or hardware configuration.** Review the script before use, back up important data, and test in a virtual machine first.

This project preserves the original script at `/xkaliber-nvidia`. The original is historical source material and should not be executed as-is: its pasted formatting joins commands together and mixes repository definitions from different distributions.

## Scope

The maintained script provides an interactive menu for selected Debian-family systems:

- Basic development dependencies
- Local DNS caching with dnsmasq bound to localhost
- ZRAM generator
- Docker and Distrobox
- Waydroid installation using the distribution's package manager and official repository setup
- GNOME or Plasma Mobile
- Steam
- GPU information and distribution-appropriate graphics package guidance
- Snap
- Cubic on supported Ubuntu-family releases
- System information

Arch Linux is not supported by this APT-based script. The historical Archstrap/Cubic integration needs a separate implementation and testing track.

## Run

Inspect first:

```bash
bash -n scripts/xkaliber-nvidia.sh
less scripts/xkaliber-nvidia.sh
```

Then, on a disposable test machine or VM:

```bash
chmod +x scripts/xkaliber-nvidia.sh
./scripts/xkaliber-nvidia.sh
```

The script asks for administrator access when needed. Choosing a menu item can install packages or change system configuration. Do not run it on a production system without reviewing the selected operation.

## GPU handling

The script identifies GPU vendors from PCI information and reports the active kernel driver. It installs Mesa userspace packages for AMD/Intel where available and uses distribution-specific NVIDIA package tooling where available. It does **not** promise automatic hardware-perfect driver selection, install CUDA by default, or modify kernel firmware.

## Contributions

Please report the distribution/version, kernel version, GPU model, and relevant command output when reporting a problem. Never include passwords, private keys, or other secrets.

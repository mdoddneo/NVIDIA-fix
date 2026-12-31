# Manual validation checklist

Run static checks before any functional testing:

```bash
bash -n scripts/xkaliber-nvidia.sh
```

If ShellCheck is installed:

```bash
shellcheck scripts/xkaliber-nvidia.sh
```

Then test in disposable virtual machines for each target release.

- [ ] Confirm the menu opens and exits cleanly.
- [ ] Confirm invalid menu input is handled.
- [ ] Confirm system information works without installing optional packages.
- [ ] Test each installation option independently.
- [ ] Verify dnsmasq listens only on 127.0.0.1.
- [ ] Verify Docker group changes are opt-in.
- [ ] Verify graphics detection reports devices without changing drivers unless explicitly confirmed.
- [ ] Test NVIDIA driver installation only on a snapshot with the correct distribution repositories configured.
- [ ] Record distribution version, kernel version, GPU model, commands, and results.

Do not mark a platform as supported until these checks pass on that platform.

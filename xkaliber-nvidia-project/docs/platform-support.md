# Platform support

| Platform | Status | Notes |
|---|---|---|
| Debian | Experimental | APT-based options; package availability depends on release and enabled components. |
| Ubuntu | Experimental | APT-based options; Ubuntu-specific NVIDIA tooling is used when available. |
| Linux Mint | Experimental | Ubuntu-family assumptions may vary by Mint release. |
| Kali Linux | Experimental | Debian-derived, but repositories and package versions differ; validate each option. |
| Arch Linux | Not supported by this script | The original Archstrap/Cubic integration is a separate engineering task. |

No distribution/hardware combination is certified. Test in a virtual machine first and inspect each selected operation before using it on a working system.

#!/usr/bin/env bash
# Root-owned config for the desktop. Run as root by bootstrap.sh.
set -euo pipefail

# niri holds ~1 GiB of VRAM on NVIDIA unless the driver is told not to keep
# freed buffers around. https://github.com/YaLTeR/niri/wiki/Nvidia
install -Dm644 /dev/stdin /etc/nvidia/nvidia-application-profiles-rc.d/50-limit-free-buffer-pool-in-wayland-compositors.json <<'JSON'
{
    "rules": [
        {
            "pattern": { "feature": "procname", "matches": "niri" },
            "profile": "Limit Free Buffer Pool On Wayland Compositors"
        }
    ],
    "profiles": [
        {
            "name": "Limit Free Buffer Pool On Wayland Compositors",
            "settings": [ { "key": "GLVidHeapReuseRatio", "value": 0 } ]
        }
    ]
}
JSON

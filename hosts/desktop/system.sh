#!/usr/bin/env bash
# Root-owned config for the desktop. Run as root by bootstrap.sh.
set -euo pipefail

# NVIDIA's driver keeps freed OpenGL buffers in a per-process pool, which can
# leave a compositor holding ~1 GiB of VRAM. This caps the pool for the mango
# process. The fix is documented by niri (https://niri-wm.github.io/niri/Nvidia.html)
# and reported for wlroots compositors generally; check it took effect with
# `nvidia-smi` (mango should sit near 100 MiB, not 1 GiB).
install -Dm644 /dev/stdin /etc/nvidia/nvidia-application-profiles-rc.d/50-limit-free-buffer-pool-in-wayland-compositors.json <<'JSON'
{
    "rules": [
        {
            "pattern": { "feature": "procname", "matches": "mango" },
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

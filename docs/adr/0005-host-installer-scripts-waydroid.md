# Host installer under scripts/waydroid

Status: accepted

The **Host installer** lives under `scripts/waydroid/` using shell and Python, consistent with `build.py` and `scripts/env.py`. It performs **Container install** (overlay, init hooks, SELinux policy steps) and writes the **Waydroid target marker**. It pairs with the Magisk app inside the **Waydroid container** for modules and updates—not with **Boot-image install** from the app.
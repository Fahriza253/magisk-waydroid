# Waydroid runtime detection: marker plus heuristic

Status: accepted

The Magisk app and daemon treat the environment as a **Waydroid container** when (1) the **Host installer** has written a marker under `/data/adb` (authoritative), and optionally when (2) heuristics agree (properties, missing boot block devices, etc.). Heuristics alone must not enable **Container install** UI on emulators such as AVD without the marker.
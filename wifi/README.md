# WiFi desired state (UniFi)

Declarative WLAN config for the Sutliff UniFi controller (`site: default`).

- `wifi.yaml` — desired WLAN fields (no secrets).
- `apply.py` — idempotent reconciler (name-matched PUT of managed fields + force-provision adopted APs).
- CI: `.gitea/workflows/wifi.yml` validates on PR, reconciles on push to `main` (path-gated on `wifi/**`).

## Secrets (Gitea Actions, reeds/cloud-infra)
- `UNIFI_USERNAME`
- `UNIFI_PASSWORD`

Secrets (WLAN passphrases / iapp keys) are intentionally **not** in git; they remain in the controller.

## Notes
- Manages WLAN config only (SSID/band/security/isolation/roaming/rates/DTIM). Does **not** manage radio channels/power, AP device config, or network/VLAN definitions.
- Refuses to create/delete WLANs (safety) — only reconciles existing named WLANs.
- `l2_isolation: true` = client isolation at AP (L2). Use for same-subnet isolation.

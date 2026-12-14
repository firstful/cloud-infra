#!/usr/bin/env python3
"""Reconcile wifi/wifi.yaml desired WLAN state to a UniFi controller.

- Matches WLANs by name (no create/delete; fails on unknown names).
- Resolves `network` name -> networkconf_id.
- PUTs only managed fields (partial update) so secrets (x_passphrase,
  x_iapp_key, private_preshared_keys) are preserved.
- Force-provisions all adopted APs when any WLAN was changed.

Env:
  UNIFI_BASE      e.g. https://unifi.unifi.svc.cluster.local:8443
  UNIFI_USER
  UNIFI_PASS
  WIFI_YAML       path to wifi.yaml (default: wifi/wifi.yaml)
  DRY_RUN         if "1", print planned changes but do not PUT/provision
"""
import json
import os
import ssl
import sys
import urllib.request
import urllib.parse
from http.cookiejar import CookieJar

import yaml

BASE = os.environ["UNIFI_BASE"].rstrip("/")
USER = os.environ["UNIFI_USER"]
PASS = os.environ["UNIFI_PASS"]
YAML_PATH = os.environ.get("WIFI_YAML", "wifi/wifi.yaml")
DRY_RUN = os.environ.get("DRY_RUN") == "1"
INSECURE = os.environ.get("UNIFI_INSECURE", "1") == "1"

# Fields we manage (desired-state). Anything not listed is left as-is on the
# controller (including secrets like x_passphrase, x_iapp_key, *_preshared_keys).
MANAGED_FIELDS = [
    "enabled",
    "hide_ssid",
    "wlan_bands",
    "security",
    "wpa_mode",
    "wpa_enc",
    "l2_isolation",
    "is_guest",
    "ap_group_mode",
    "fast_roaming_enabled",
    "bss_transition",
    "mcastenhance_enabled",
    "no2ghz_oui",
    "uapsd_enabled",
    "pmf_mode",
    "wpa3_support",
    "wpa3_transition",
    "wpa3_fast_roaming",
    "minrate_setting_preference",
    "minrate_ng_enabled",
    "minrate_ng_data_rate_kbps",
    "minrate_na_enabled",
    "minrate_na_data_rate_kbps",
    "dtim_mode",
    "dtim_ng",
    "dtim_na",
]


def die(msg):
    print(f"ERROR: {msg}", file=sys.stderr)
    sys.exit(1)


def main():
    desired = yaml.safe_load(open(YAML_PATH))
    if desired.get("version") != 1:
        die(f"unsupported version: {desired.get('version')!r}")
    wlans = desired.get("wlans") or []
    if not wlans:
        die("no wlans defined")

    ctx = ssl._create_unverified_context() if INSECURE else None
    jar = CookieJar()
    opener = urllib.request.build_opener(
        urllib.request.HTTPSHandler(context=ctx),
        urllib.request.HTTPCookieProcessor(jar),
    )

    def req(method, path, body=None):
        url = BASE + path
        data = None
        headers = {"Accept": "application/json"}
        if body is not None:
            data = json.dumps(body).encode()
            headers["Content-Type"] = "application/json"
        # attach CSRF token from cookie if present
        for c in jar:
            if c.name == "csrf_token":
                headers["X-Csrf-Token"] = c.value
        r = urllib.request.Request(url, data=data, headers=headers, method=method)
        try:
            resp = opener.open(r, timeout=30)
            raw = resp.read()
        except urllib.error.HTTPError as e:
            raw = e.read()
            die(f"{method} {path} -> HTTP {e.code}: {raw[:500]!r}")
        try:
            return json.loads(raw)
        except Exception:
            die(f"{method} {path} returned non-JSON: {raw[:500]!r}")

    # Prime CSRF cookie (legacy controller flow)
    try:
        opener.open(BASE + "/manage/", timeout=30).read()
    except Exception:
        pass

    login = req("POST", "/api/login", {"username": USER, "password": PASS, "remember": True})
    if login.get("meta", {}).get("rc") != "ok":
        die(f"login failed: {login.get('meta')}")

    nets = req("GET", "/api/s/default/rest/networkconf")
    net_by_name = {n["name"]: n["_id"] for n in nets.get("data", [])}
    current = req("GET", "/api/s/default/rest/wlanconf")
    cur_by_name = {w["name"]: w for w in current.get("data", [])}

    changed = []
    for spec in wlans:
        name = spec.get("name")
        if not name:
            die("wlan entry missing name")
        cur = cur_by_name.get(name)
        if not cur:
            die(f"wlan {name!r} not found on controller (refusing to create; create manually with secrets first)")
        net_name = spec.get("network")
        if not net_name or net_name not in net_by_name:
            die(f"wlan {name!r}: network {net_name!r} not found (known: {sorted(net_by_name)})")

        payload = {}
        for f in MANAGED_FIELDS:
            if f in spec:
                payload[f] = spec[f]
        payload["networkconf_id"] = net_by_name[net_name]

        # Compute diff against current for reporting / idempotency.
        diffs = {}
        for k, v in payload.items():
            if cur.get(k) != v:
                diffs[k] = {"from": cur.get(k), "to": v}
        if not diffs:
            print(f"OK   {name}: no changes")
            continue

        print(f"PLAN {name}: {len(diffs)} field(s) to update")
        for k, dv in diffs.items():
            print(f"  - {k}: {dv['from']!r} -> {dv['to']!r}")

        if DRY_RUN:
            changed.append(name)
            continue

        res = req("PUT", f"/api/s/default/rest/wlanconf/{cur['_id']}", payload)
        if res.get("meta", {}).get("rc") != "ok":
            die(f"PUT {name} failed: {res.get('meta')}")
        # verify by re-read
        after = req("GET", f"/api/s/default/rest/wlanconf/{cur['_id']}")
        after_obj = (after.get("data") or [{}])[0]
        bad = [k for k in payload if after_obj.get(k) != payload[k]]
        if bad:
            die(f"{name}: fields did not stick after PUT: {bad} (got {[ (k, after_obj.get(k)) for k in bad ]})")
        print(f"APPLIED {name}")
        changed.append(name)

    if not changed:
        print("No WLAN changes; skipping AP provision.")
        return

    if DRY_RUN:
        print(f"DRY_RUN: would force-provision APs (changed: {changed})")
        return

    devs = req("GET", "/api/s/default/stat/device")
    aps = [d for d in devs.get("data", []) if d.get("type") == "uap" and d.get("adopted")]
    if not aps:
        die("no adopted APs found to provision")
    for ap in aps:
        mac = ap.get("mac")
        name = ap.get("name") or mac
        res = req("POST", "/api/s/default/cmd/devmgr", {"cmd": "force-provision", "mac": mac})
        if res.get("meta", {}).get("rc") != "ok":
            die(f"force-provision {name} ({mac}) failed: {res.get('meta')}")
        print(f"PROVISIONED {name} {mac}")

    print(f"Done. Changed WLANs: {changed}. Provisioned APs: {len(aps)}.")


if __name__ == "__main__":
    main()

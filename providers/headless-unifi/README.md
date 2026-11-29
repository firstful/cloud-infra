# headless-unifi (OpenTofu adapter)

Desired state for the [headless-unifi](../../../headless-unifi) service. The
module renders one config document (inline templates included) and POSTs it to
`/api/config` with the `Mastercard/restapi` provider. The service turns the
document into per-AP `system_cfg`/`mgmt_cfg` and serves it on the next inform.

```
git push (this dir) -> CI -> tofu apply -> POST /api/config -> AP informs -> setparam
```

## Secrets

CI supplies these as Gitea Actions secrets (mapped to `TF_VAR_*` in
`.gitea/workflows/headless-unifi.yml`):

| Variable | Secret | Notes |
|---|---|---|
| `api_token` | `HEADLESS_UNIFI_API_TOKEN` | bearer for the config API |
| `master_secret` | `HEADLESS_UNIFI_MASTER_SECRET` | derives site/syslog/IAPP/mesh keys |
| `ap_authkeys` | `HEADLESS_UNIFI_AP_AUTHKEYS` | JSON object, `{"mac":"32hex"}`, from `ace.device.x_authkey` |
| `wlan_psks` | `HEADLESS_UNIFI_WLAN_PSKS` | JSON object, SSID name -> passphrase |
| `ap_users` | `HEADLESS_UNIFI_AP_USERS` | JSON list of `{name,password}` (password is the crypt hash from `users.N.password`) |

## Templates

`templates/<template>/{system,mgmt}.cfg` are sanitized per-model/role
`setparam` bodies (see the service's `tools/sanitize_setparam.py`). They contain
`{{TOKEN}}` placeholders, never secrets.

Current templates:

- `uap-ac-lite-mesh/` — generated from a real fw 6.8.2 capture of the meshed
  UAP-AC-Lite. Validated byte-for-byte against the capture (968 lines, only
  regenerated keys differ).

To add a model/role: force-provision it, decrypt the `setparam`, run the
sanitizer, drop the result in `templates/<name>/`, and reference it from
`access_points`.

## State

There is no remote backend for this module yet: state lives on the runner and
may be lost between runs. That is safe here because apply is a full-document
POST; a lost state only means the object is created again with identical
content.

## Apply

`apply` is manual (`workflow_dispatch` on `main`, `unifi-apply` environment).
There is no automatic apply on push.

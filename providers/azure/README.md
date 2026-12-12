# Azure (OpenTofu)

Firstful subscription (`46a15cf7-436f-49c7-972f-e54716ac47fc`, tenant
`f6483ed3-4857-4155-953f-09cc83f7f550`).

## Scope (initial, import-only)

- Resource groups: `are-we-fcked_group` (centralus), `rg-sutliff-dashboard` (eastus2)
- Static Web Apps (Free): `are-we-fcked`, `sutliff-dashboard`
- Custom domains (Ready): `arewefucked.xyz`, `ffilt.us`

No auto-apply. Import existing resources and reach a clean plan before any apply.

Notes (Firstful adoption, 2026-12-12):
- Custom domains: already-Ready domains import with empty
  `validation_type`/`validation_token` (schema still requires
  `validation_type`). Config sets `cname-delegation` plus
  `ignore_changes = [validation_type, validation_token]` to satisfy the
  schema without forcing a destroy/recreate. Do not remove the ignore.
- `sutliff-dashboard` has live `app_settings` (4 keys). They are modelled as
  `var.sutliff_dashboard_app_settings` (sensitive map). Supply values via
  `terraform.tfvars` (local, gitignored) or CI secrets
  (`TF_VAR_sutliff_dashboard_app_settings`); never commit values.

## Auth

- **Local bootstrap:** `az login --use-device-code` then `use_cli=true` (provider uses CLI). Session is local only.
- **CI (Gitea Actions):** dedicated service principal (Contributor scoped to the subscription / RGs) as repo secrets:
  - `ARM_CLIENT_ID`
  - `ARM_CLIENT_SECRET`
  - `ARM_TENANT_ID`
  - `ARM_SUBSCRIPTION_ID`

Also requires existing state-backend secrets: `OCI_TFSTATE_S3_ACCESS`, `OCI_TFSTATE_S3_SECRET`.
Never commit secrets or tfvars.

## Import

```sh
cd providers/azure
export AWS_ACCESS_KEY_ID=... AWS_SECRET_ACCESS_KEY=...   # state backend (OCI S3-compat)
# local: az login + TF_VAR_use_cli=true TF_VAR_subscription_id=... TF_VAR_tenant_id=...
tofu init
tofu import azurerm_resource_group.are_we_fcked       /subscriptions/46a15cf7-436f-49c7-972f-e54716ac47fc/resourceGroups/are-we-fcked_group
tofu import azurerm_resource_group.sutliff_dashboard  /subscriptions/46a15cf7-436f-49c7-972f-e54716ac47fc/resourceGroups/rg-sutliff-dashboard
tofu import azurerm_static_web_app.are_we_fcked        /subscriptions/46a15cf7-436f-49c7-972f-e54716ac47fc/resourceGroups/are-we-fcked_group/providers/Microsoft.Web/staticSites/are-we-fcked
tofu import azurerm_static_web_app.sutliff_dashboard   /subscriptions/46a15cf7-436f-49c7-972f-e54716ac47fc/resourceGroups/rg-sutliff-dashboard/providers/Microsoft.Web/staticSites/sutliff-dashboard
tofu import azurerm_static_web_app_custom_domain.arewefucked_xyz /subscriptions/46a15cf7-436f-49c7-972f-e54716ac47fc/resourceGroups/are-we-fcked_group/providers/Microsoft.Web/staticSites/are-we-fcked/customDomains/arewefucked.xyz
tofu import azurerm_static_web_app_custom_domain.ffilt_us        /subscriptions/46a15cf7-436f-49c7-972f-e54716ac47fc/resourceGroups/rg-sutliff-dashboard/providers/Microsoft.Web/staticSites/sutliff-dashboard/customDomains/ffilt.us
tofu plan -lock=false
```

Gate: clean/no-op plan (no destroys/replaces) before any apply.
Local probe (CLI-auth, restored live state): `No changes` expected after the
notes above. Note the azurerm provider is very slow to configure on small
hosts — `tofu plan` can take minutes; run it in the background / with generous
timeouts.

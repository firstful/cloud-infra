# cloud-infra

IaC for Reed's cloud provider accounts. **OpenTofu only** (declarative, no
clickops). Targets:

- **OCI** (us-chicago-1, free-tier-only) in `providers/oci/`
- **Cloudflare** (all Sutliff edge config) in `providers/cloudflare/`
- **Azure** (Firstful subscription, imported SWAs/RGs) in `providers/azure/`

## Layout

- `providers/oci/` — the OCI tenancy root module (VCN, subnet, instance, etc.)
- `providers/cloudflare/` — Cloudflare zone/DNS, Access, tunnel ingress,
  Worker/R2/Queue/Email Routing, and pending zone settings/rulesets. See its
  README and `TOKEN.md`.
- `providers/azure/` — Azure Static Web Apps + resource groups (Firstful). See
  its README for auth/import.
- `switches/<unique-id>.yaml` — desired state for managed network switches,
  keyed by switch MAC (no separators, lowercase). Pushed by CI to the
  `dlink-switch-manager` service, which converges eventually; CI watches
  `/health` until Healthy or >2min failure (`.gitea/workflows/switches.yml`).
  Switch credentials live in a k8s Secret, never in this repo.
- `.gitea/workflows/tofu.yml` — CI: fmt + validate + plan on PR, gated apply
  on manual dispatch; apply is never automatic.
- `.gitea/workflows/drift.yml` — scheduled drift plan (detailed exit code).

## Rules

1. **Zero spend** (see cloud profile SOUL.md): every resource must be
   Always-Free-eligible. `plan` must show no cost-incurring changes.
2. State is remote in the OCI free-tier Object Storage bucket, keyed per
   provider. Never commit `*.tfstate*`, `.terraform/`, or secrets.
3. Cloudflare credentials: Gitea Actions secret `CLOUDFLARE_API_TOKEN`.
   Exact required scopes are documented in `providers/cloudflare/TOKEN.md`.
   Do not reuse an in-use operational token; do not print or commit values.
   Azure credentials (CI): `ARM_CLIENT_ID`, `ARM_CLIENT_SECRET`,
   `ARM_TENANT_ID`, `ARM_SUBSCRIPTION_ID` (dedicated SP). Local bootstrap may
   use `az login` CLI auth.
4. Adoption gate: import existing resources by ID and reach a clean `tofu
   plan` before applying anything. Unreadable surfaces stay documented in
   `providers/cloudflare/docs/CLOUDFLARE-INVENTORY.md`, not guessed at.

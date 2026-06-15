# Deploying Cynep to Azure

This repo ships with everything needed to run the site on Azure with full CI/CD.

## Architecture

```
┌────────────┐     git push     ┌──────────────────┐    plan + apply    ┌──────────────────────────────────┐
│  GitHub    │ ───────────────▶ │  Azure DevOps    │ ─────────────────▶ │  Azure Resource Group            │
│  cynep-    │                  │  Pipeline        │                    │  ┌───────────────────────────┐   │
│  website   │                  │  (4 stages)      │                    │  │ Storage Account ($web)    │   │
└────────────┘                  └──────────────────┘                    │  │ — index/error: index.html │   │
                                         │                              │  └─────────────┬─────────────┘   │
                                         │ az storage blob upload-batch │                │ origin           │
                                         ▼                              │  ┌─────────────▼─────────────┐   │
                                  upload HTML / CSS                     │  │ Azure CDN (Microsoft SKU) │   │
                                  purge CDN                             │  │ — HTTPS only              │   │
                                                                        │  │ — gzip / brotli           │   │
                                                                        │  └─────────────┬─────────────┘   │
                                                                        └────────────────┼─────────────────┘
                                                                                         ▼
                                                                                 https://cynep-prod-XXXX-endpoint.azureedge.net
```

**Why Storage + CDN, not Static Web Apps?** Static Web Apps is great, but Storage + CDN demonstrates a real Terraform/IaC story, gives finer control over caching and headers, and keeps the door open for Front Door / WAF later. Either is a fine choice for a static site.

## Folder layout

```
.
├── *.html / styles.css            ← site files (uploaded to $web by the pipeline)
├── azure-pipelines.yml            ← the pipeline
└── infra/
    ├── providers.tf               ← azurerm + random + remote backend declaration
    ├── main.tf                    ← RG + Storage Account + CDN
    ├── variables.tf               ← inputs
    ├── outputs.tf                 ← outputs (consumed by the pipeline)
    ├── terraform.tfvars.example   ← copy → terraform.tfvars
    └── bootstrap/
        ├── bootstrap.ps1          ← one-time tfstate backend setup (Windows)
        └── bootstrap.sh           ← same, for bash
```

## One-time setup

### 1. Azure prerequisites

- An Azure subscription (free tier is fine — the site fits well inside it).
- [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli) installed locally.
- `az login` completed.

### 2. Bootstrap the Terraform state backend

Storing state remotely in Azure Storage so the pipeline and your laptop see the same state. This is a one-time step.

```powershell
# Windows
cd infra\bootstrap
.\bootstrap.ps1 -SubscriptionId "00000000-0000-0000-0000-000000000000"
```

```bash
# macOS / Linux / WSL
cd infra/bootstrap
./bootstrap.sh 00000000-0000-0000-0000-000000000000
```

The script prints four values (`TF_STATE_RG`, `TF_STATE_STORAGE`, `TF_STATE_CONTAINER`, `TF_STATE_KEY`). Save them — you'll paste them into a pipeline variable group next.

### 3. Create the Azure DevOps project

1. Sign in to <https://dev.azure.com> with the same account that owns your Azure subscription.
2. Create a new **organization** (free tier is fine).
3. Create a new **project** — e.g. `Cynep`. Pick **Git** as the version-control type. (Visibility = private is the right default.)

### 4. Connect Azure DevOps to your GitHub repo

The site code lives at `github.com/tejoguntakatta/cynep-website`. Azure Pipelines reads `azure-pipelines.yml` from there and runs it.

1. In your ADO project → **Project settings → Service connections → New** → **GitHub**.
2. Authorize against your GitHub account. Name it `github-cynep`.

### 5. Create the Azure service connection

The pipeline uses this to talk to your Azure subscription as a service principal.

1. **Project settings → Service connections → New** → **Azure Resource Manager** → **Workload identity federation (recommended)** or **Service principal (automatic)**.
2. Pick your subscription, scope: **Subscription**, leave RG blank (the pipeline creates one).
3. Name it **exactly** `cynep-azure` (the pipeline variable `azureServiceConnection` expects this name).
4. After it's created, go to the Azure Portal → the auto-created service principal → IAM → make sure it has **Contributor** on the subscription (the default).

### 6. Create the pipeline variable group

1. ADO → **Pipelines → Library → + Variable group**.
2. Name it **exactly** `cynep-prod`.
3. Add four variables (values from the bootstrap script output):

| Name | Example value |
|---|---|
| `TF_STATE_RG` | `rg-cynep-tfstate` |
| `TF_STATE_STORAGE` | `tfstatecynep4823` |
| `TF_STATE_CONTAINER` | `tfstate` |
| `TF_STATE_KEY` | `cynep-website.tfstate` |

4. Toggle **"Allow access to all pipelines"** on (or grant per-pipeline).

### 7. Add a production environment with approvals

1. ADO → **Pipelines → Environments → New environment** → name it `production`.
2. Open it → **⋯ → Approvals and checks → + → Approvals**.
3. Add yourself (or your team) as a required approver. This means every apply waits for a human before touching Azure.

### 8. Create the pipeline

1. ADO → **Pipelines → New pipeline**.
2. Source: **GitHub**.
3. Pick `tejoguntakatta/cynep-website`.
4. **Existing Azure Pipelines YAML file** → `/azure-pipelines.yml` on branch `main`.
5. **Save** (don't run yet — first run will trigger the approval on `production`).

### 9. Run it

Hit **Run pipeline** on the pipeline page (or just push a commit to `main`).

The pipeline will:

1. **Validate** — HTML lint, `terraform fmt -check`, `terraform validate`.
2. **Plan** — `terraform plan`, publishes the plan as an artifact.
3. **Apply** — waits for your approval, then `terraform apply`.
4. **Deploy** — uploads HTML + CSS to `$web`, purges the CDN.

The final task prints the live site URL — something like `https://cynep-prod-4823-endpoint.azureedge.net/`. The first CDN propagation can take ~5 minutes.

## Local development against the same Terraform state

If you want to run Terraform from your laptop (e.g. for a quick `plan`), use the same backend config:

```bash
cd infra
terraform init \
  -backend-config="resource_group_name=$TF_STATE_RG" \
  -backend-config="storage_account_name=$TF_STATE_STORAGE" \
  -backend-config="container_name=$TF_STATE_CONTAINER" \
  -backend-config="key=$TF_STATE_KEY"

cp terraform.tfvars.example terraform.tfvars   # then edit
terraform plan
```

## Cost expectations

| Resource | Cost (typical) |
|---|---|
| Storage account (LRS, < 1GB, < 10k requests/mo) | ~$0.10 / month |
| Azure CDN Standard Microsoft (< 10GB transfer) | ~$1 / month |
| Terraform state storage | <$0.05 / month |

**Roughly $1–2 / month** for a low-traffic marketing site. If traffic spikes, CDN is metered per GB transferred — see <https://azure.microsoft.com/pricing/details/cdn/>.

## Adding a custom domain

1. In your DNS provider, add a CNAME from `www.cynep.com` to the CDN endpoint hostname (something like `cynep-prod-4823-endpoint.azureedge.net`).
2. Set `custom_domain = "www.cynep.com"` in `terraform.tfvars` (or in a `tfvars` file the pipeline reads).
3. Push — the pipeline will provision the custom domain and a CDN-managed TLS cert. The cert can take 30–60 minutes to issue.

## Tearing it all down

```bash
cd infra
terraform destroy
```

To also remove the tfstate backend, delete the bootstrap resource group manually:

```bash
az group delete --name rg-cynep-tfstate --yes
```

# smol-ivan-infra

Shared AWS infrastructure (Terraform) used by several apps that live in their own repositories: a recipe book, a calorie tracker and a portfolio. Region: `us-west-2`. Only native `aws` provider resources are used.

Tooling is provided by a Nix flake; nothing needs to be installed globally.

## Getting started

Requires Nix (with flakes) and direnv.

```sh
direnv allow
```

This loads the dev shell with `terraform`, `tflint`, `awscli2`, `lefthook` and `jq`, and sets `AWS_PROFILE=iam-smol-ivan`.

Install the git hooks once:

```sh
lefthook install
```

If your AWS SSO session has expired, run `aws sso login`.

## What lives here and why

| Directory | Resource | Why |
| --- | --- | --- |
| `bootstrap/` | S3 bucket `smol-ivan-tfstate-<account_id>` | Remote state for this repo and, later, for the apps. Versioned, SSE-S3, no public access, TLS-only, `prevent_destroy`, non-current versions expire after 90 days. |
| `stack/` | Route 53 hosted zone and records | One zone for the domain, shared by all apps. |
| `stack/` | GitHub Actions OIDC provider | Lets any repo in the account authenticate without long-lived keys. |
| `stack/` | Role `smol-ivan-infra-ci-plan` | Read-only role for running `terraform plan` in CI. |
| `stack/` | AWS Budget | 5 USD per month; email at 80% actual and 100% forecasted. |
| `stack/` | SSM parameters under `/shared/` | How apps discover the values above without hard-coding them. |

```mermaid
flowchart LR
  subgraph bootstrap
    S3[(S3 state bucket)]
  end
  subgraph stack
    R53[Route 53 zone]
    OIDC[GitHub OIDC provider]
    ROLE[ci-plan role]
    BUD[AWS Budget]
    SSM[SSM /shared/*]
  end
  GH[GitHub Actions] -- OIDC --> OIDC
  OIDC --> ROLE
  ROLE -- lockfile only --> S3
  stack -- state --> S3
  R53 --> SSM
  OIDC --> SSM
  S3 --> SSM
  APPS[App repos] -- data.aws_ssm_parameter --> SSM
```

## Bootstrap order

1. **bootstrap**: `cd bootstrap && terraform init && terraform apply`. It uses local state because the bucket does not exist yet.
2. **Migrate the state** into the new bucket. See [`bootstrap/README.md`](bootstrap/README.md).
3. **stack**:
   ```sh
   cd stack
   cp backend.hcl.example backend.hcl            # set <account_id>
   cp terraform.tfvars.example terraform.tfvars  # set domain, email and records
   terraform init -backend-config=backend.hcl
   terraform plan
   terraform apply
   ```
4. **Copy the DNS records** from Namecheap into `dns_records`, and apply again.
5. **Change the nameservers** in Namecheap to the `name_servers` output.

> [!WARNING]
> **Before changing the nameservers, recreate in Route 53 every record that exists in Namecheap**: the portfolio root (`A`, currently an EC2 IP), `MX`, `TXT` (SPF, DKIM, verification), `CNAME` and any others. The moment the nameservers change, Namecheap's records stop being used. Any record missing from Route 53 means downtime or lost mail. Compare both lists record by record first, then lower the TTLs a day ahead if you can.

## Reading the parameters from an app

| Parameter | Value |
| --- | --- |
| `/shared/dns/zone_id` | Hosted zone ID |
| `/shared/dns/zone_name` | Domain name |
| `/shared/github/oidc_provider_arn` | ARN of the GitHub OIDC provider |
| `/shared/terraform/state_bucket` | Name of the state bucket |

```hcl
data "aws_ssm_parameter" "zone_id" {
  name = "/shared/dns/zone_id"
}

resource "aws_route53_record" "app" {
  zone_id = data.aws_ssm_parameter.zone_id.value
  name    = "recipes.example.com"
  type    = "CNAME"
  ttl     = 300
  records = ["example.cloudfront.net"]
}
```

## CI

`.github/workflows/ci.yml` runs on every pull request: `terraform fmt -check -recursive`, then `init -backend=false`, `validate` and `tflint` in `bootstrap/` and `stack/`.

### The `ci-plan` role and why it has explicit denies

The role trusts only tokens with `aud = sts.amazonaws.com` and `sub = repo:smol-ivan/smol-ivan-infra:*`. It has:

- `ReadOnlyAccess` (managed), which is what `terraform plan` needs to refresh resources.
- `s3:PutObject` and `s3:DeleteObject` only on `<key>.tflock` of this stack, so Terraform can take its state lock.
- An inline policy with explicit `Deny`:
  - `s3:GetObject` on everything except this stack's state key and its `.tflock`.
  - `secretsmanager:GetSecretValue` on everything.
  - `ssm:GetParameter`, `ssm:GetParameters` and `ssm:GetParametersByPath` on everything outside `/shared/*`.

**Why:** the state files of the other apps will contain secrets in plaintext (database passwords, keys). `ReadOnlyAccess` can read S3 objects, so without the denies this role could read them, and a plan run from a pull request could leak them. An explicit `Deny` beats any `Allow`.

Note that the S3 deny is written with `NotResource`, so it also blocks `s3:GetObject` in buckets other than the state bucket. A stack that reads objects with `data "aws_s3_object"` will not work in this role.

### Enabling the CI plan job

The `plan` job in `ci.yml` is commented out because the role and the bucket do not exist until the first apply of `stack/`.

1. Apply `stack/` and read the output `ci_plan_role_arn`.
2. In the GitHub repository, create these Actions variables:
   - `CI_PLAN_ROLE_ARN`: the role ARN.
   - `TF_BACKEND_HCL`: the contents of `backend.hcl`.
   - `TF_VARS`: the contents of `terraform.tfvars`.
3. Uncomment the `plan` job.

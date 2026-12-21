# smol-ivan-infra

Infrastructure-as-code repository (Terraform on AWS). Tooling is provided by a Nix flake; nothing needs to be installed globally.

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

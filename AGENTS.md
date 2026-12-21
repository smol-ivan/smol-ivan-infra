# Agent rules

- Never run `terraform apply` or `terraform destroy`. You may run `terraform fmt`, `terraform validate`, `tflint` and `terraform plan`; the owner runs apply.
- Never push or open pull requests unless explicitly asked.
- Check the exit code of every command. Never pipe output through `tail` or `head`.
- Use Conventional Commits, and one branch per task.
- Write code and docs in English.

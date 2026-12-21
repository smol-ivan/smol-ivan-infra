# bootstrap

Creates the S3 bucket that stores Terraform state (`smol-ivan-tfstate-<account_id>`).
The first run uses **local state**, because the bucket does not exist yet.

```sh
cd bootstrap
terraform init
terraform plan
terraform apply
```

## Migrating the local state into the bucket

1. Add a backend block to `versions.tf`, inside the `terraform {}` block:

   ```hcl
   backend "s3" {
     bucket       = "smol-ivan-tfstate-<account_id>"
     key          = "bootstrap/terraform.tfstate"
     region       = "us-west-2"
     use_lockfile = true
     encrypt      = true
   }
   ```

2. Migrate:

   ```sh
   terraform init -migrate-state
   ```

   Answer `yes` when asked to copy the existing state.

3. Check that the object exists, then delete the local files:

   ```sh
   aws s3 ls s3://smol-ivan-tfstate-<account_id>/bootstrap/
   rm terraform.tfstate terraform.tfstate.backup
   ```

4. Commit the backend block.

# Separate Environment Roots

This directory demonstrates an alternative to Terraform workspaces.

Each environment is an independent Terraform root module:

- `dev/`
- `stage/`

Each environment can have its own:

- Provider configuration
- Backend configuration
- Variables
- State
- AWS account or region
- Deployment permissions

Both environments reuse the shared module in `../../modules/ec2_instance`.

Run `terraform init`, `terraform validate`, and `terraform plan` from an environment directory. Do not apply these examples unless the environment values and backend are configured for the intended account.

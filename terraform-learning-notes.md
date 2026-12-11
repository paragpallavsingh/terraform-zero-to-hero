# Terraform Learning Notes

## What We Learned

We completed Terraform fundamentals, an EC2 exercise, and a Day 2 AWS project with networking, EC2, S3, Apache, and an Application Load Balancer.

## Core Workflow

Terraform needs a provider to communicate with an infrastructure platform. We used the AWS provider.

```hcl
terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}
```

AWS credentials were configured through the AWS CLI:

```bash
aws configure
aws sts get-caller-identity
```

Use IAM roles, IAM Identity Center, or restricted IAM users where possible. Never place AWS keys directly in Terraform files or commit them to Git.

## Safe Terraform Lifecycle

```bash
terraform fmt -recursive
terraform init
terraform validate
terraform plan -out=approved.plan
terraform apply approved.plan
```

- `terraform fmt`: formats Terraform files.
- `terraform init`: downloads providers and initializes the working directory; it does not create resources.
- `terraform validate`: checks syntax and configuration structure.
- `terraform plan`: previews changes.
- `terraform apply`: creates or changes infrastructure.
- `terraform destroy`: removes resources managed by the configuration.

Saving the plan and applying that exact plan is safer than reviewing one plan and later running an unrelated plain `terraform apply`.

## Plan Symbols

```text
+    create
~    update in place
-/+  destroy and recreate
-    destroy
```

Always investigate replacement and destroy actions before approving a plan.

## Terraform State

State records the relationship between Terraform configuration and real infrastructure.

```bash
terraform state list
terraform show
terraform state show <resource-address>
```

Example addresses:

```text
aws_instance.webserver1
module.ec2_instance.aws_instance.example
```

Do not manually edit `terraform.tfstate`. Do not commit state files without understanding the security implications because state may contain sensitive information.

## What We Built and Verified

Day 1 created and destroyed one EC2 instance.

Day 2 created:

- VPC and two public subnets
- Internet gateway, route table, and associations
- Security group
- Two EC2 instances
- Apache web servers through user data
- S3 bucket
- Application Load Balancer, target group, and listener

The ALB initially returned `502 Bad Gateway` because both targets failed health checks. Direct requests returned `Connection refused`, showing that no web server was listening on port 80. The AMI was Amazon Linux 2023, but the original script used Ubuntu commands (`apt` and `apache2`). We corrected it to use `dnf` and `httpd`, replaced the instances, and verified two HTTP `200 OK` responses from different backend instances.

All 16 resources were then destroyed successfully. The Terraform state list was empty and no load balancers remained.

## Troubleshooting Lessons

### Terraform syntax

Resource blocks need braces:

```hcl
resource "aws_instance" "example" {
  ami           = var.ami_id
  instance_type = "t2.micro"
}
```

### AMIs are region-specific

The AMI, provider region, and subnet must be compatible. Retrieve a current AMI instead of relying on old examples.

### Match user data to the operating system

Amazon Linux 2023 commonly uses:

```bash
dnf install -y httpd
systemctl enable httpd
systemctl start httpd
```

Ubuntu commonly uses `apt` and `apache2`.

### User data and replacement

User data generally runs during first boot. Changing the script does not necessarily rerun it on an existing instance. For a temporary lab, force replacement after reviewing the plan:

```bash
terraform plan -replace=aws_instance.webserver1 -replace=aws_instance.webserver2
terraform apply -replace=aws_instance.webserver1 -replace=aws_instance.webserver2
```

### ALB troubleshooting

Check target health:

```bash
aws elbv2 describe-target-health \
  --target-group-arn "$TG_ARN" \
  --output table \
  --region us-east-1
```

`Target.FailedHealthChecks` plus `Connection refused` usually means that the backend service is not listening on the health-check port.

### S3 bucket names

S3 bucket names are globally unique across AWS accounts. Use lowercase letters, numbers, hyphens, and an account-specific or random suffix.

### Partial apply

An apply can create some resources and fail on another. After an error:

```bash
terraform state list
terraform plan
```

Fix the configuration and create a new plan. Do not blindly reuse an old saved plan after changing configuration.

## Beginner Checklist

Before deployment:

- Verify the AWS account with `aws sts get-caller-identity`.
- Confirm the region.
- Confirm the AMI exists in that region.
- Review security group exposure.
- Review all `+`, `~`, `-/+`, and `-` plan actions.
- Consider costs, especially load balancers and NAT gateways.

After deployment:

- Run `terraform state list`.
- Check outputs with `terraform output`.
- Test the application or resource.
- Check service and target health when applicable.

For temporary labs:

```bash
terraform destroy
terraform state list
```

## Day 3: Terraform Modules

Day 3 introduced reusable local modules. We used this structure:

```text
Day-3/
├── main.tf
└── modules/
    └── ec2_instance/
        ├── main.tf
        ├── variables.tf
        └── outputs.tf
```

The root module calls the child module:

```hcl
module "ec2_instance" {
  source              = "./modules/ec2_instance"
  ami_value           = "ami-example"
  instance_type_value = "t2.micro"
  subnet_id_value     = "subnet-example"
}
```

### Module inputs

The child module declares input variables:

```hcl
variable "ami_value" {
  description = "AMI ID for the EC2 instance"
  type        = string
}
```

The child resource consumes them:

```hcl
resource "aws_instance" "example" {
  ami                         = var.ami_value
  instance_type               = var.instance_type_value
  subnet_id                   = var.subnet_id_value
  associate_public_ip_address = true
}
```

### Module outputs

The child module exposes a value:

```hcl
output "public_ip_address" {
  description = "Public IP address of the EC2 instance"
  value       = aws_instance.example.public_ip
}
```

The root module consumes the child output:

```hcl
output "ec2_public_ip" {
  description = "Public IP address returned by the EC2 child module"
  value       = module.ec2_instance.public_ip_address
}
```

The flow is:

```text
Root module inputs
  -> child module variables
  -> child resources
  -> child module outputs
  -> root module outputs
```

### Module-qualified resource addresses

Resources created by a child module appear in state with the module path:

```text
module.ec2_instance.aws_instance.example
```

This identifies both the module instance and the resource inside it.

### Provider ownership

The root module should normally configure the AWS provider. A reusable child module should not contain its own provider block unless there is a specific advanced requirement.

```hcl
provider "aws" {
  region = "us-east-1"
}
```

### Day 3 workflow and verification

We used:

```bash
terraform fmt -recursive
terraform init
terraform validate
terraform plan -out=day3.tfplan
terraform apply day3.tfplan
terraform state list
terraform output
terraform destroy
```

The plan created one module-managed EC2 instance:

```text
Plan: 1 to add, 0 to change, 0 to destroy.
```

We verified the root output with:

```bash
terraform output -raw ec2_public_ip
```

We then destroyed the Day 3 instance and confirmed that the Day 3 state was empty. The unrelated training and Crossplane-managed instances were not destroyed because they were not present in the Day 3 Terraform state.

### Day 3 troubleshooting lessons

- A module output is referenced as `module.<module_name>.<output_name>`; there is no `.output` segment.
- Output names with hyphens are awkward; names such as `public_ip_address` are easier to reference.
- Changing a saved plan requires creating a new plan. Do not reuse an old plan after editing configuration.
- A `terraform.tfvars` file causes warnings if it contains values for undeclared root variables.
- AMI IDs and subnet IDs are environment-specific. They should eventually be supplied through variables or data sources rather than hardcoded.
- `terraform refresh` updates state from real infrastructure but does not create missing output declarations.
- A module plan showing `1 to add, 0 to change, 0 to destroy` affects only the module resource shown in the plan.

## Next Topic

Day 4: remote state and state locking with an S3 backend and DynamoDB. We will first create and verify the backend infrastructure, then initialize Terraform and review the plan before applying resources.

## Day 4: Remote State and Locking

Day 4 introduced remote Terraform state using an S3 backend and state locking.

### Backend resources

The backend infrastructure was bootstrapped separately with AWS CLI before `terraform init`:

```text
S3 state bucket:  parag-terraform-state-093366266570
DynamoDB table:   terraform-lock
DynamoDB key:     LockID
Region:           us-east-1
```

The backend configuration initially used:

```hcl
terraform {
  backend "s3" {
    bucket         = "parag-terraform-state-093366266570"
    key            = "day4/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "terraform-lock"
  }
}
```

The S3 bucket and DynamoDB table must exist before `terraform init`; Terraform cannot initialize an S3 backend using resources that it has not created yet. This is why backend bootstrap infrastructure is kept separate from the workload configuration.

### Day 4 workload

The Day 4 Terraform configuration managed:

- One EC2 instance using the current Amazon Linux AMI and subnet
- One unique test S3 bucket

The backend bucket and DynamoDB table were intentionally not managed by this workload. The DynamoDB resource was retained as commented reference/bootstrap code.

The workload plan was:

```text
Plan: 2 to add, 0 to change, 0 to destroy.
```

Apply succeeded and the remote state was stored at:

```text
s3://parag-terraform-state-093366266570/day4/terraform.tfstate
```

### S3-native lock file migration

Terraform reported that `dynamodb_table` is deprecated and recommended `use_lockfile`.

We first tested both settings together:

```hcl
use_lockfile   = true
dynamodb_table = "terraform-lock"
```

`terraform init -reconfigure`, `terraform validate`, and `terraform plan` succeeded with no infrastructure changes. We then migrated the active Day 4 backend to S3-native locking only:

```hcl
terraform {
  backend "s3" {
    bucket       = "parag-terraform-state-093366266570"
    key          = "day4/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
```

After migration:

```bash
terraform init -reconfigure
terraform validate
terraform plan
```

The plan showed no changes. The state lock is now represented by a temporary S3 lock object, normally using the `.tflock` suffix. The DynamoDB table remains in AWS for migration/reference and should not be deleted until we confirm that no other lab uses it.

### Day 4 safety lessons

- Backend storage and locking infrastructure must exist before backend initialization.
- A workload configuration should not create the backend that stores its own state.
- Keep backend resources separate from workload resources.
- `terraform init -reconfigure` is required after backend configuration changes.
- Saved plans must be regenerated after configuration changes.
- Remote state may exist even when `terraform state list` initially reports no state before the first apply.
- The S3 backend bucket and lock table must not be destroyed with the Day 4 workload.

### Day 4 cleanup

Destroy only the resources managed by the Day 4 workload:

```bash
cd ~/terraform-zero-to-hero/Day-4
terraform plan -destroy
```

Review the plan. It should contain only:

```text
aws_instance.parag-day4
aws_s3_bucket.s3_bucket
```

Then run:

```bash
terraform destroy
```

Enter `yes` only when the plan does not include the backend bucket or DynamoDB table. After completion:

```bash
terraform state list
aws s3 ls s3://parag-terraform-state-093366266570/day4/ --region us-east-1
```

The workload state should be empty, while the remote state bucket and `terraform-lock` table remain available for future remote-state practice.
### Day 4 S3 destroy experiment

We uploaded an object to the Terraform-managed test bucket and tested cleanup behavior.

With the default setting:

```hcl
force_destroy = false
```

Terraform destroyed the EC2 instance but failed to delete the non-empty S3 bucket:

```text
BucketNotEmpty
```

The object was removed manually with:

```bash
aws s3 rm s3://parag-day4-test-093366266570/destroy-test.txt --region us-east-1
```

We also tested the `force_destroy` setting:

```hcl
resource "aws_s3_bucket" "s3_bucket" {
  bucket        = "parag-day4-test-093366266570"
  force_destroy = true
}
```

After changing the configuration, a new destroy plan was required:

```bash
terraform plan -destroy -out=day4-force-destroy.tfplan
terraform apply day4-force-destroy.tfplan
```

The bucket was deleted successfully after its object was removed. This demonstrated that saved plans are immutable: changing the configuration does not update an existing plan.

The Day 4 workload state is now empty. The backend resources remain intentionally preserved:

```text
S3 backend bucket: parag-terraform-state-093366266570
DynamoDB table:    terraform-lock
```

Do not run a destroy command against the backend bucket or lock table while they are needed for remote-state practice.
## Day 5: Terraform Provisioners

Day 5 demonstrated Terraform provisioners with an EC2 instance:

- `file` provisioner copied `app.py` to `/home/ubuntu/app.py`.
- `remote-exec` connected over SSH and installed Python and Flask.
- An SSH `connection` block used the Terraform-created EC2 key pair.
- A Flask application was started on port 80.

The Day 5 configuration created eight resources:

```text
aws_instance.server
aws_internet_gateway.igw
aws_key_pair.example
aws_route_table.RT
aws_route_table_association.rta1
aws_security_group.webSg
aws_subnet.sub1
aws_vpc.myvpc
```

The application was verified at the EC2 public IP and returned:

```text
Hello, Terraform!
```

### Provisioner troubleshooting

The original background command was:

```bash
sudo python3 app.py &
```

The process stopped after the SSH provisioner session ended. Running it with `nohup` kept it running:

```bash
sudo nohup python3 /home/ubuntu/app.py > /tmp/terraform-flask.log 2>&1 < /dev/null &
```

The browser test initially used HTTPS, but the application listened on HTTP port 80. The correct test was:

```bash
curl -i http://<public-ip>
```

### Provisioner lessons

- Provisioners depend on SSH connectivity, key pairs, usernames, package managers, and timing.
- A successful resource creation does not always mean the provisioner application is running.
- Check the service locally with `ss`, `ps`, and `curl`.
- Provisioners are generally a last resort; prefer cloud-init/user data, image baking, or configuration management for production.
- When provisioner code changes, a new plan is required. Existing provisioners generally run during resource creation, so instance replacement may be needed to rerun them.
- Use `terraform plan -out` and apply the reviewed plan.

### Day 5 cleanup

Create and review a destroy plan:

```bash
terraform plan -destroy -out=day5-destroy.tfplan
```

The plan should contain only the eight Day 5 resources listed above. Apply it only after confirming that no unrelated resources are included.
## Day 6: Terraform Workspaces

Day 6 introduced Terraform workspaces for maintaining separate state files while reusing the same configuration.

The configuration mapped workspace names to EC2 instance types:

```hcl
variable "instance_type" {
  type = map(string)

  default = {
    dev   = "t2.micro"
    stage = "t2.medium"
    prod  = "t2.xlarge"
  }
}

instance_type = lookup(var.instance_type, terraform.workspace, "t2.micro")
```

The lookup worked as expected:

```text
dev   -> t2.micro
stage -> t2.medium
prod  -> t2.xlarge
```

### Workspace commands

```bash
terraform workspace list
terraform workspace show
terraform workspace new dev
terraform workspace select dev
terraform workspace delete <workspace>
```

Each workspace has separate Terraform state. We created and planned `dev`, `stage`, and `prod` without applying the more expensive environments. The plans confirmed the workspace-specific instance types.

The default workspace is separate from `dev`, `stage`, and `prod`. A resource created in `dev` does not appear in the state when `stage` is selected.

### Workspace lessons

- `terraform.workspace` returns the currently selected workspace name.
- `lookup()` can select environment-specific values from a map.
- A saved plan is associated with the state and configuration context used to create it; generate a fresh plan after changing workspaces or configuration.
- Workspaces separate Terraform state but do not automatically create separate AWS accounts, credentials, regions, or security boundaries.
- Workspaces are useful for simple environment variations, but separate root modules or repositories may be clearer for strongly isolated production environments.
- Avoid applying an expensive workspace such as `prod` just to test lookup behavior; planning is sufficient.
- Environment-specific values such as AMI IDs should be supplied through variables or data sources rather than hardcoded.

### Day 6 cleanup

When a workspace has resources, select that workspace before destroying them:

```bash
terraform workspace select dev
terraform plan -destroy -out=day6-dev-destroy.tfplan
terraform apply day6-dev-destroy.tfplan
terraform state list
```

A resource in `dev` is not destroyed while `stage` or `default` is selected. Always check the active workspace before applying or destroying:

```bash
terraform workspace show
```
### Day 6 separate environment roots

We also created a plan-only enterprise-style example under:

```text
Day-6/environments/
├── README.md
├── dev/
│   └── main.tf
└── stage/
    └── main.tf
```

Each environment directory is an independent Terraform root module. Each can have its own provider, backend, variables, state, AWS account, region, and permissions while both reuse the shared module in `../../modules/ec2_instance`.

This differs from workspaces:

```text
Workspaces: one root configuration with separate workspace state
Environment folders: separate root configurations with independent boundaries
```

The environment folders were used for structure and plan-only learning; no resources were applied from them.

### Practical environment guidance

- Use workspaces for lightweight, similar, temporary environments.
- Use separate root folders for dev, stage, and production when backends, accounts, regions, permissions, or deployment controls differ.
- Keep reusable resource logic in shared modules.
- Keep real `terraform.tfvars`, state, plan files, and `.terraform/` directories out of Git.
- Commit `.terraform.lock.hcl` files for reproducible provider selection.
## Day 7: Terraform and Vault

Day 7 demonstrated storing a secret in HashiCorp Vault and reading it with Terraform.

### Lab architecture

```text
Terraform on training VM
  -> creates temporary Ubuntu EC2 host
  -> creates restricted security group
  -> creates an AWS key pair from ~/.ssh/id_rsa.pub
  -> connects with ~/.ssh/id_rsa over SSH
  -> installs Vault with remote-exec

Vault EC2 host
  -> runs Vault in development mode
  -> stores secret/test-secret

Terraform Vault provider
  -> reads secret/test-secret
```

The security group allowed SSH and Vault access only from the training VM public IP using a `/32` CIDR, rather than exposing these ports to the whole internet.

### Vault test

Vault was started in development mode and verified as initialized and unsealed. A test secret was stored and read successfully:

```bash
vault kv put secret/test-secret foo="hello-from-vault"
vault kv get secret/test-secret
```

Terraform then used the Vault provider and a `vault_kv_secret_v2` data source to read the secret. The Terraform output was marked sensitive:

```hcl
output "vault_secret_value" {
  value     = data.vault_kv_secret_v2.test.data["foo"]
  sensitive = true
}
```

The `sensitive` flag hides the value from normal CLI output, but it does not guarantee that the value is absent from Terraform state. State files and Vault tokens must never be committed.

### SSH and Vault troubleshooting

- An SSH command without a username attempted to log in as `root`; the correct Ubuntu command was `ssh -i ~/.ssh/id_rsa ubuntu@<vault-ip>`.
- The public key was uploaded to AWS through `aws_key_pair`; the private key stayed on the training VM.
- Vault was tested through its health endpoint and the Vault CLI.
- Vault development mode uses in-memory storage, a root token, and plain HTTP. It is for learning only; the secret disappears when the process or instance stops.
- Production alternatives include managed Vault or AWS Secrets Manager with TLS, durable encrypted storage, workload identity, least-privilege policies, audit logging, and secret retrieval at application runtime.

### Provider lock files

Files named `.terraform.lock.hcl` contain provider checksums, not credentials. They should be committed so provider downloads can be verified and reproduced. Generated `.terraform/`, state, plan, variable, and private-key files should remain ignored.

### Day 7 cleanup

The temporary Vault resources were destroyed successfully:

```text
aws_instance.vault
aws_key_pair.vault
aws_security_group.vault
```

The Day 7 Terraform state was empty after cleanup. The development Vault secret was also lost as expected because it was stored in in-memory development storage.
## Day 9: EKS Terraform Network Design

The Day 9 Terraform network stack created a training VPC with two public subnets in separate Availability Zones. Public subnets were chosen to keep the lab simple and avoid NAT Gateway cost.

### Training network

- VPC CIDR: `10.30.0.0/16`
- Public subnet A: `10.30.1.0/24` in `us-east-1a`
- Public subnet B: `10.30.2.0/24` in `us-east-1b`
- Internet Gateway and public route table
- Public IP assignment enabled

### Public versus private subnets

A public subnet has a route to an Internet Gateway. A private subnet has no direct route to an Internet Gateway and normally uses a NAT Gateway for outbound internet access.

Public worker-node subnets are convenient for training because they use fewer resources, avoid NAT Gateway cost, and are easier to troubleshoot. They are generally not preferred for enterprise production because nodes may receive public IP addresses, the attack surface is larger, and load-balancer and worker-node concerns are mixed in one subnet tier.

### Typical enterprise EKS design

```text
VPC
|-- Public subnets: internet-facing load balancers and NAT Gateways
`-- Private subnets: EKS worker nodes, workloads, and internal load balancers
```

Typical routing:

```text
Public subnet:  0.0.0.0/0 -> Internet Gateway
Private subnet: 0.0.0.0/0 -> NAT Gateway in a public subnet
```

Enterprise improvements commonly include private worker-node subnets in at least two Availability Zones, one NAT Gateway per Availability Zone, VPC endpoints for ECR/S3/STS/CloudWatch, restricted EKS API endpoint access, VPC flow logs, and no public IP assignment on worker nodes.

The Day 9 public-subnet design is suitable for learning and temporary labs, not an automatic production architecture.

### Day 9 Terraform state lesson

Separate live directories are separate Terraform root modules and should normally have separate state:

```text
live/dev/01-network
live/dev/02-security-iam
live/dev/03-eks-cluster
live/dev/04-eks-addons
```

Keep reusable logic in `modules/` and environment-specific values in `live/`. Commit `.terraform.lock.hcl`; do not commit `.terraform/`, state files, saved plans, or secrets.

### Day 9 completed Terraform checkpoint

The first three Terraform EKS layers were completed and pushed to Git:

```text
modules/vpc/
modules/iam-roles/
modules/eks/

live/dev/01-network/
live/dev/02-security-iam/
live/dev/03-eks-cluster/
```

The Terraform-managed environment included:

- VPC `vpc-0ba0b2bd4a006c8f4`
- Public subnets `subnet-0ace98ffbcd4eaf90` and `subnet-098a76d53efe4ba2a`
- Terraform-managed EKS IAM roles
- EKS cluster `terraform-dev-eks`
- Managed node group `terraform-dev-eks-general-nodes`

Terraform verified the cluster with:

```text
No changes. Your infrastructure matches the configuration.
```

The Terraform cluster was kept separate from the Crossplane cluster `platform-eks-pps`. They use different VPCs, subnets, IAM roles, cluster names, and ownership systems. Crossplane and Terraform must never manage the same AWS resources at the same time.

### Terraform root modules and generated files

Each live directory is an independent Terraform root module and state boundary. Repeated files such as `backend.tf`, `versions.tf`, `variables.tf`, `main.tf`, and `outputs.tf` are normal and provide explicit isolation for lifecycle, state, permissions, and deployment pipelines.

Commit:

```text
*.tf
*.md
.terraform.lock.hcl
```

Ignore:

```text
.terraform/
*.tfstate
*.tfstate.*
*.tfplan
*.plan
*.tfvars
*.tfvars.json
```

The `.terraform.lock.hcl` file belongs in Git because it records provider versions and checksums. Terraform state and saved plans do not belong in Git.

### Provider plugin cache

A shared plugin cache avoids downloading the same provider package separately in every Terraform root:

```bash
mkdir -p ~/.terraform.d/plugin-cache
export TF_PLUGIN_CACHE_DIR="$HOME/.terraform.d/plugin-cache"
```

The plugin cache is only a provider-package cache. It does not own infrastructure, state, locks, modules, or drift detection. Each root still keeps its own `.terraform/` directory and lock file.

The source of truth remains the Terraform configuration and `.terraform.lock.hcl`.

### Remote-state recovery lesson

The shared S3 backend bucket was deleted in the training environment. The AWS resources continued to exist, but Terraform lost the remote state mapping. This demonstrated that state storage is critical infrastructure.

The network state was recovered from the local `terraform.tfstate.backup` and pushed to a recreated S3 backend. A fresh plan returned:

```text
No changes. Your infrastructure matches the configuration.
```

The IAM state was recovered by importing the existing IAM roles and policy attachments. A fresh plan also returned no changes.

The EKS node group later could not be imported because the shared environment no longer contained the expected remote node group. This was a training-environment cleanup issue, not a repository-code issue.

### Enterprise backend lessons

A production state backend should have:

- A dedicated state or platform account
- Restricted delete permissions
- S3 versioning
- Encryption
- Public access blocked
- Separate state keys per root module
- Backup or replication
- CI/CD-managed credentials
- Recovery procedures tested in advance

The Day 9 repository checkpoint intentionally stops before `04-eks-addons`. Preliminary add-on files were not pushed, leaving the repository clean through the network, IAM, and EKS cluster layers.


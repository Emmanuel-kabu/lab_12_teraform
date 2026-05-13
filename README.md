# Lab 1.2 — VPC, Subnets & Network Setup for Data Platform

Terraform implementation of the data-platform VPC: one public subnet for egress
infrastructure, two private subnets in separate AZs for databases and compute,
plus VPC endpoints to keep AWS-service traffic off the NAT Gateway.

## Architecture

```
VPC 10.0.0.0/16
├── public-1a   10.0.1.0/24   us-east-1a   → IGW
│   └── NAT Gateway (+ Elastic IP)
├── private-1a  10.0.2.0/24   us-east-1a   tier=db        → NAT
└── private-1b  10.0.3.0/24   us-east-1b   tier=compute   → NAT

Route tables
├── public  : 0.0.0.0/0 → IGW
└── private : 0.0.0.0/0 → NAT  (+ S3/DynamoDB gateway endpoints)

Security groups
├── sg-public-nat      : ingress 443 from 0.0.0.0/0
├── sg-private-compute : ingress all from self + from sg-public-nat
└── sg-private-db      : ingress 3306, 5432 from sg-private-compute

VPC endpoints
├── S3              (Gateway,   free)
├── DynamoDB        (Gateway,   free)
└── Secrets Manager (Interface, ~$7/mo, both private subnets, private DNS on)
```

## Prerequisites

- Terraform `>= 1.5`
- AWS credentials with VPC/EC2 permissions (`AWS_PROFILE` or env vars)
- Lab 1.1 complete (IAM roles in place)

## Usage

```powershell
# 1. Configure inputs
Copy-Item terraform.tfvars.example terraform.tfvars
# edit terraform.tfvars

# 2. Plan & apply
terraform init
terraform plan -out tfplan
terraform apply tfplan

# 3. Inspect outputs (vpc_id, subnet IDs, SG IDs, endpoint IDs)
terraform output
```

### Cost control

The NAT Gateway costs ~$0.045/hr + $0.045/GB processed (~$232/month if left
running 24/7). To stop the bill without tearing down the rest of the VPC:

```powershell
terraform apply -var="enable_nat_gateway=false"
```

Private subnets lose their `0.0.0.0/0 → NAT` route but **can still reach S3,
DynamoDB, and Secrets Manager** through the VPC endpoints. Flip the variable
back to `true` when you need general internet egress again.

To destroy everything:

```powershell
terraform destroy
```

## File layout

| File | Purpose |
|---|---|
| `versions.tf` | Terraform + AWS provider version constraints, backend stub |
| `providers.tf` | AWS provider with `default_tags` |
| `variables.tf` | Inputs (region, project, env, CIDR, subnet maps, toggles) with validation |
| `locals.tf` | `name_prefix` and merged `common_tags` |
| `vpc.tf` | VPC resource (DNS support + hostnames enabled) |
| `subnets.tf` | Public + private subnets via `for_each` over input maps |
| `gateways.tf` | Internet Gateway, Elastic IP, NAT Gateway (toggleable) |
| `route_tables.tf` | Public and private route tables + associations |
| `security_groups.tf` | Three SGs with self-reference and SG-to-SG rules |
| `vpc_endpoints.tf` | S3 + DynamoDB gateway endpoints, Secrets Manager interface |
| `outputs.tf` | IDs consumed by downstream labs |
| `terraform.tfvars.example` | Template for local variable values |

## Inputs

| Variable | Default | Notes |
|---|---|---|
| `aws_region` | `us-east-1` | |
| `project_name` | `data-platform` | Lowercase, used as resource prefix |
| `environment` | `dev` | One of `dev`, `staging`, `prod` |
| `vpc_cidr` | `10.0.0.0/16` | |
| `public_subnets` | one subnet in `us-east-1a` | Map of `{ cidr_block, availability_zone }` |
| `private_subnets` | two subnets, tiers `db` and `compute` | Adds `tier` for grouping |
| `enable_nat_gateway` | `true` | Set `false` to drop NAT + EIP |
| `enable_dns_support` | `true` | Needed for interface endpoint DNS |
| `enable_dns_hostnames` | `true` | Needed for interface endpoint DNS |
| `additional_tags` | `{}` | Merged into `default_tags` |

## Key outputs

| Output | Shape | Used for |
|---|---|---|
| `vpc_id` | string | Anything inside the VPC |
| `private_subnet_ids_by_tier` | `{ db = [...], compute = [...] }` | RDS subnet groups, EC2/Glue placement |
| `security_group_ids` | `{ public_nat, private_compute, private_db }` | Attaching to workloads |
| `vpc_endpoint_ids` | `{ s3, dynamodb, secrets_manager }` | Policy attachments |
| `nat_gateway_public_ip` | string or `null` | Allow-listing in third-party services |

## Design notes

- **Gateway endpoints** (S3, DynamoDB) are attached only to the private route
  table — the public subnet doesn't need them and adding them there can create
  asymmetric routing.
- **Interface endpoint** for Secrets Manager is in both private subnets for AZ
  redundancy, with `private_dns_enabled = true` so SDK calls resolve to the
  endpoint without code changes.
- **Self-reference** on `sg-private-compute` uses `self = true` instead of a
  separate rule resource to keep the SG and its rules in one place without a
  Terraform cycle.
- **`map_public_ip_on_launch = false`** on the public subnet — the NAT Gateway
  uses its own EIP, and anything else placed there should opt in explicitly.
- **`create_before_destroy`** on security groups so renames or rule edits don't
  break dependent resources during apply.

## Next steps

- Lab 1.3: S3 bucket + bucket policy referencing this VPC's `s3` endpoint.
- Future labs: RDS in `private_subnet_ids_by_tier.db`, EC2/Glue in
  `private_subnet_ids_by_tier.compute`.
- Production: enable the S3 backend block in `versions.tf` for remote state.

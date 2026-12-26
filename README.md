# Terraform AWS Web Application

A small, auto-scaling web application on AWS, defined entirely in Terraform.

## Architecture

```
Internet -> Application Load Balancer -> Auto Scaling group (2-4 EC2, two Availability Zones)
```

- VPC with two public subnets in different Availability Zones
- Application Load Balancer, with optional HTTPS
- Auto Scaling group with health-check replacement, CPU target tracking and rolling updates
- Amazon Linux 2023 servers running Apache
- CloudWatch alarms for unhealthy servers and server errors, with optional email
- Optional private subnets behind a NAT gateway
- Shell access through SSM Session Manager (no SSH port, no keys)

## Security

- Web servers accept traffic from the load balancer only
- IMDSv2 required, root volumes encrypted
- VPC default security group has no rules
- Servers can only open outbound HTTPS connections

## Trade-offs

This is a low-cost demo, not a production setup:

- By default, servers sit in public subnets to avoid the cost of a NAT gateway.
- Private mode uses a single NAT gateway, so it depends on one Availability Zone.
- Without a certificate, traffic is plain HTTP.
- No WAF, access logs or flow logs.

Skipped scanner checks and their reasons are listed in `.checkov.yaml`.

## Requirements

- Terraform 1.11 or newer
- AWS credentials that can manage VPC, EC2, Auto Scaling, load balancer and IAM resources

## Deploy

```bash
terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

Apply waits until the servers pass their health checks. Open the `url` output.

```bash
terraform destroy   # when finished: these resources cost money while running
```

## Configuration

| Variable | Default | Purpose |
|---|---|---|
| `region` | `us-east-1` | AWS region |
| `project` | `tf-web` | Resource name prefix |
| `environment` | `dev` | `dev`, `staging` or `prod` |
| `owner` | `yash` | Owner tag |
| `vpc_cidr` | `10.0.0.0/16` | VPC address range |
| `instance_type` | `t3.micro` | x86_64 instance type |
| `min_size` / `max_size` | `2` / `4` | Server count |
| `certificate_arn` | none | ACM certificate; enables HTTPS |
| `alarm_email` | none | Where alarm emails go |
| `enable_private_subnets` | `false` | Private servers behind a NAT gateway (extra cost) |

For HTTPS you need a domain: request an ACM certificate in the same region, set
`certificate_arn`, and point the domain at the `load_balancer_dns_name` output.

## Remote state (optional, recommended)

State is stored locally by default. To move it to S3 with native locking:

```bash
terraform -chdir=bootstrap init
terraform -chdir=bootstrap apply -var="state_bucket_name=YOUR-UNIQUE-NAME"
cp backend.tf.example backend.tf     # then edit the bucket name and region
terraform init -migrate-state
```

## Deploy from GitHub Actions (optional)

The `deploy` workflow signs in to AWS with OIDC, so no access keys are stored.

1. Set up remote state (above) and commit `backend.tf`.
2. In GitHub, create an environment named `production`, add yourself as a required
   reviewer if your plan allows it, and restrict it to the `main` branch.
3. Create the role. The subject must match your repository exactly. Repositories created
   after July 15, 2026 include numeric IDs
   (`repo:OWNER@OWNER_ID/REPO@REPO_ID:environment:production`); older ones use
   `repo:OWNER/REPO:environment:production`.

   ```bash
   terraform -chdir=bootstrap apply \
     -var="state_bucket_name=YOUR-UNIQUE-NAME" \
     -var="github_oidc_subject=YOUR-SUBJECT"
   ```

   If your account already has GitHub's OIDC provider, add `-var="create_oidc_provider=false"`.
   Keep passing these variables on later bootstrap runs, or Terraform will remove the role.
4. Add repository variables `AWS_ROLE_ARN`, `AWS_REGION` and `TF_STATE_BUCKET`.
5. Run the `deploy` workflow and choose `plan` or `apply`.

## Checks

```bash
terraform fmt -check -recursive
terraform validate
terraform test                                     # mocked, no AWS account needed
tflint --init && tflint --recursive --config "$PWD/.tflint.hcl"
pip install checkov==3.4.17 && checkov --directory . --config-file .checkov.yaml
```

GitHub Actions runs these on every pull request and on pushes to `main`.

## Credits

Started from Abhishek Veeramalla's Terraform AWS tutorial, then extended.

## License

MIT, see [LICENSE](LICENSE).

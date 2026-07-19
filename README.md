# VProfile AWS Infrastructure with Terraform

This project deploys the VProfile Java web application on AWS using Terraform.

The infrastructure includes an Application Load Balancer, private Tomcat EC2 instances, Auto Scaling, Amazon RDS MariaDB, ElastiCache Memcached, Amazon MQ RabbitMQ, Route 53 private DNS, IAM, and S3 artifact storage.

## Architecture

```text
Internet
   |
   v
Application Load Balancer
Public Subnets
   |
   v
Auto Scaling Group
Tomcat EC2 Instances
Private Application Subnets
   |
   +-----------------------+
   |           |           |
   v           v           v
RDS         Memcached   Amazon MQ
MariaDB                 RabbitMQ
Private Data Subnets
```

The infrastructure is distributed across two Availability Zones in `us-east-1`.

## AWS Services

- Amazon VPC
- Public and private subnets
- Internet Gateway
- NAT Gateway
- Application Load Balancer
- EC2 Launch Template
- EC2 Auto Scaling Group
- Amazon RDS MariaDB
- Amazon ElastiCache Memcached
- Amazon MQ RabbitMQ
- Amazon Route 53 private hosted zone
- Amazon S3
- AWS IAM
- AWS Systems Manager Session Manager

## Network Design

| Tier | CIDR Blocks |
|---|---|
| VPC | `10.0.0.0/16` |
| Public subnets | `10.0.1.0/24`, `10.0.2.0/24` |
| Private application subnets | `10.0.11.0/24`, `10.0.12.0/24` |
| Private data subnets | `10.0.21.0/24`, `10.0.22.0/24` |

Route 53 provides private DNS names for the backend services:

```text
db.vprofile.internal
cache.vprofile.internal
mq.vprofile.internal
```

## Application Flow

```text
Client
  |
  v
Application Load Balancer :80
  |
  v
Tomcat EC2 Instances :8080
  |
  +--> RDS MariaDB :3306
  +--> ElastiCache Memcached :11211
  +--> Amazon MQ RabbitMQ AMQPS :5671
```

## High Availability

- The Application Load Balancer uses two public subnets.
- Tomcat instances run in two private application subnets.
- The Auto Scaling Group maintains two application instances.
- ELB health checks monitor the `/login` endpoint.
- Unhealthy application instances can be replaced automatically.
- The Auto Scaling health check grace period is 300 seconds.

## Prerequisites

Install the following tools:

- Terraform
- AWS CLI
- Java 17
- Maven
- Git

Configure an AWS CLI profile:

```bash
aws configure --profile your-aws-cli-profile
```

Verify the AWS account before deployment:

```bash
export AWS_PROFILE="your-aws-cli-profile"
export AWS_REGION="us-east-1"
export AWS_DEFAULT_REGION="us-east-1"

aws sts get-caller-identity
```

## Build the Application

Terraform uploads the following local artifacts to S3:

- `vprofile-v2.war`
- `db_backup.sql`

Build the VProfile application before running Terraform:

```bash
cd /path/to/sourcecodeseniorwr

mvn clean package -DskipTests
```

The generated WAR should exist at:

```text
target/vprofile-v2.war
```

## Configuration

Copy the example variables file:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Update the required values:

```hcl
aws_profile = "your-aws-cli-profile"

db_password = "REPLACE_WITH_A_STRONG_DATABASE_PASSWORD"
mq_password = "REPLACE_WITH_A_STRONG_RABBITMQ_PASSWORD"

war_file_path       = "/path/to/vprofile-v2.war"
db_backup_file_path = "/path/to/db_backup.sql"
```

Never commit `terraform.tfvars`.

## Deployment

Initialize Terraform:

```bash
terraform init
```

Format and validate the configuration:

```bash
terraform fmt -recursive
terraform validate
```

Review the execution plan:

```bash
terraform plan -out=vprofile.tfplan
```

Deploy the infrastructure:

```bash
terraform apply vprofile.tfplan
```

After deployment, Terraform returns the ALB URL and the infrastructure endpoints.

## Terraform Outputs

The project provides outputs for:

- ALB DNS name
- ALB URL
- Artifact S3 bucket
- Auto Scaling Group name
- AWS region
- Memcached endpoint
- RabbitMQ private DNS
- RDS endpoint
- VPC ID

Display all outputs:

```bash
terraform output
```

## Validation

### Test the Login Page

```bash
curl -sS \
  -o /dev/null \
  -w 'Login HTTP status: %{http_code}\n' \
  "$(terraform output -raw alb_url)/login"
```

Expected result:

```text
Login HTTP status: 200
```

### Test RabbitMQ

```bash
curl -sS \
  -w '\nRabbitMQ HTTP status: %{http_code}\n' \
  "$(terraform output -raw alb_url)/user/rabbit"
```

Expected result:

```text
Rabbitmq initiated
Generated 2 Connections
6 Chanels 1 Exchage and 2 Que

RabbitMQ HTTP status: 200
```

### Check Target Health

```bash
TG_ARN="$(
  aws elbv2 describe-target-groups \
    --region us-east-1 \
    --names vprofile-tomcat-tg \
    --query 'TargetGroups[0].TargetGroupArn' \
    --output text
)"

aws elbv2 describe-target-health \
  --region us-east-1 \
  --target-group-arn "$TG_ARN" \
  --query 'TargetHealthDescriptions[].{
    Instance:Target.Id,
    State:TargetHealth.State
  }' \
  --output table
```

Both Tomcat instances should report:

```text
healthy
```

### Check the Auto Scaling Health Check

```bash
aws autoscaling describe-auto-scaling-groups \
  --region us-east-1 \
  --auto-scaling-group-names vprofile-tomcat-asg \
  --query 'AutoScalingGroups[0].{
    HealthCheckType:HealthCheckType,
    GracePeriod:HealthCheckGracePeriod,
    Desired:DesiredCapacity
  }' \
  --output table
```

Expected configuration:

```text
HealthCheckType: ELB
GracePeriod: 300
Desired: 2
```

## Security

- Tomcat EC2 instances run inside private subnets.
- RDS, Memcached, and RabbitMQ are not publicly accessible.
- Security groups use service-to-service access rules.
- EC2 administrative access uses AWS Systems Manager.
- No SSH key pair is required.
- S3 public access is blocked.
- Password variables are marked as sensitive.
- Terraform state, plans, variable files, and WAR files are excluded from Git.

For production environments:

- Store secrets in AWS Secrets Manager or Systems Manager Parameter Store.
- Use a remote Terraform backend with state locking.
- Enable correctly configured TLS for database connections.
- Add HTTPS to the Application Load Balancer.
- Restrict outbound security group rules where possible.

## Important Implementation Notes

### Application Configuration

The Java application receives its backend settings through environment variables created by the EC2 user-data script.

The configuration includes:

- JDBC URL and credentials
- Memcached hosts and ports
- RabbitMQ host, port, username, password, and SSL mode

### RabbitMQ

Amazon MQ RabbitMQ uses AMQPS on port `5671`.

The application enables RabbitMQ SSL when deployed on AWS.

### MariaDB

Database SSL is disabled in this training deployment because the legacy application JDBC configuration could not complete the TLS handshake with the selected RDS MariaDB environment.

The JDBC URL includes:

```text
sslMode=DISABLED&useSSL=false
```

Production deployments should configure trusted certificates and encrypted database connections.

### S3 Artifact Hashing

The S3 objects use `source_hash` instead of relying on multipart ETags.

This prevents unnecessary Terraform changes when large files are uploaded using multipart transfer.

### Base64 Configuration

Application environment values are stored as Base64 text by the user-data script.

The startup script preserves Base64 padding characters while decoding each configuration value.

## Troubleshooting Summary

The deployment process included resolving several real issues:

- Amazon MQ RabbitMQ credential mismatch
- Application WAR configuration based on environment variables
- Tomcat service file permissions
- Base64 padding removed during configuration parsing
- JDBC TLS handshake failure
- RabbitMQ plain AMQP connection attempted against an AMQPS endpoint
- Auto Scaling temporarily using EC2 health checks during troubleshooting
- Final Auto Scaling configuration changed back to ELB health checks

More details will be available in:

```text
docs/TROUBLESHOOTING.md
```

## Cleanup

Review the destroy plan:

```bash
terraform plan -destroy
```

Destroy all Terraform-managed resources:

```bash
terraform destroy
```

Terraform will request the database and RabbitMQ passwords because they are required input variables.

Review all planned deletions carefully before confirmation.

## Repository Structure

```text
.
├── .gitignore
├── .terraform.lock.hcl
├── README.md
├── alb.tf
├── db-variables.tf
├── elasticache.tf
├── iam.tf
├── main.tf
├── mq.tf
├── outputs.tf
├── providers.tf
├── rds.tf
├── route53.tf
├── s3.tf
├── sg.tf
├── subnet-g.tf
├── template.tf
├── terraform.tfvars.example
├── userdata.sh
├── variables.tf
├── docs/
│   ├── ARCHITECTURE.md
│   └── TROUBLESHOOTING.md
└── screenshots/
    └── .gitkeep
```

## Final Tested Status

The completed deployment successfully provided:

- Two healthy Tomcat targets
- HTTP `200` from `/login`
- Working RDS read and write operations
- Working Memcached integration
- Working RabbitMQ integration over AMQPS
- Route 53 private DNS resolution
- ELB health checks enabled
- Auto Scaling desired capacity of two instances
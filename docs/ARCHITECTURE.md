# VProfile AWS Architecture

## Overview

This project deploys the VProfile Java web application on AWS using Terraform.

The architecture separates public access, application workloads, and backend data services into different subnet tiers.

## Architecture Diagram

```text
                         Internet
                            |
                            v
               Application Load Balancer
                  Public Subnets A and B
                            |
                            v
                  Auto Scaling Group
                 Tomcat EC2 Instances
             Private Application Subnets
                            |
          +-----------------+-----------------+
          |                 |                 |
          v                 v                 v
    RDS MariaDB       ElastiCache       Amazon MQ
       :3306          Memcached          RabbitMQ
                        :11211         AMQPS :5671
          |                 |                 |
          +-----------------+-----------------+
                    Private Data Subnets
```

## AWS Components

| Component | Purpose |
|---|---|
| VPC | Provides an isolated network for the deployment |
| Public subnets | Host the ALB and NAT Gateway |
| Private application subnets | Host Tomcat EC2 instances |
| Private data subnets | Host RDS, Memcached, and RabbitMQ |
| Application Load Balancer | Receives HTTP traffic and distributes it to Tomcat |
| Launch Template | Defines the EC2 configuration and user data |
| Auto Scaling Group | Maintains two Tomcat instances |
| RDS MariaDB | Stores application users and business data |
| ElastiCache Memcached | Provides application caching |
| Amazon MQ RabbitMQ | Provides messaging services |
| Route 53 | Provides private DNS names for backend services |
| S3 | Stores the WAR file and database backup |
| IAM | Allows EC2 to use SSM and download artifacts from S3 |
| Systems Manager | Provides administrative access without SSH |

## Network Layout

| Tier | CIDR Blocks |
|---|---|
| VPC | `10.0.0.0/16` |
| Public subnets | `10.0.1.0/24`, `10.0.2.0/24` |
| Private application subnets | `10.0.11.0/24`, `10.0.12.0/24` |
| Private data subnets | `10.0.21.0/24`, `10.0.22.0/24` |

The deployment uses:

```text
us-east-1a
us-east-1b
```

## Traffic Flow

### Web Traffic

```text
Internet
  |
  v
ALB port 80
  |
  v
Tomcat port 8080
```

The target group checks:

```text
/login
```

A healthy application should return a status between `200` and `399`.

## Backend Connections

Tomcat connects to the backend services using private DNS:

```text
db.vprofile.internal:3306
cache.vprofile.internal:11211
mq.vprofile.internal:5671
```

## Route 53 Private DNS

The following records are created inside the private hosted zone:

| DNS Name | Backend |
|---|---|
| `db.vprofile.internal` | RDS MariaDB |
| `cache.vprofile.internal` | ElastiCache Memcached |
| `mq.vprofile.internal` | Amazon MQ RabbitMQ |

These names can only be resolved from resources associated with the VPC.

## Security Groups

The main access paths are:

```text
Internet
  |
  v
ALB Security Group :80
  |
  v
Tomcat Security Group :8080
  |
  +--> RDS Security Group :3306
  +--> Cache Security Group :11211
  +--> MQ Security Group :5671
```

Backend services accept traffic from the Tomcat security group rather than from public IP addresses.

## Application Deployment

The EC2 user-data script:

1. Installs Java, AWS CLI, and Tomcat.
2. Downloads the application WAR from S3.
3. Deploys the WAR as `ROOT.war`.
4. Creates application environment configuration.
5. Creates a systemd service for Tomcat.
6. Starts Tomcat as a non-root user.

## Application Configuration

The application receives configuration through environment variables:

```text
JDBC_URL
DB_USER
DB_PASSWORD

MEMCACHED_ACTIVE_HOST
MEMCACHED_ACTIVE_PORT
MEMCACHED_STANDBY_HOST
MEMCACHED_STANDBY_PORT

RABBITMQ_HOST
RABBITMQ_PORT
RABBITMQ_USER
RABBITMQ_PASSWORD
RABBITMQ_SSL
```

The user-data template stores these values as Base64 text and decodes them before Tomcat starts.

## High Availability

The application layer provides high availability through:

- Two Availability Zones
- Two private application subnets
- Two Tomcat instances
- An Application Load Balancer
- An Auto Scaling Group
- ELB health checks
- Automatic replacement of unhealthy instances

The final Auto Scaling configuration is:

```text
HealthCheckType: ELB
HealthCheckGracePeriod: 300 seconds
DesiredCapacity: 2
MinimumCapacity: 2
MaximumCapacity: 4
```

## Current Training Limitations

This is a training deployment rather than a production-ready platform.

Current limitations include:

- One NAT Gateway
- One Memcached node
- A single-instance RabbitMQ broker
- RDS is not configured as Multi-AZ
- ALB currently uses HTTP rather than HTTPS
- Database TLS is disabled because of a legacy JDBC compatibility issue
- Terraform state is stored locally
- Secrets are supplied through Terraform variables

A production version should use:

- Remote Terraform state with locking
- AWS Secrets Manager or Parameter Store
- HTTPS and ACM certificates
- Database TLS with trusted certificates
- Multi-AZ data services
- Restricted outbound security-group rules

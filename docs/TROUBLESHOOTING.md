# VProfile Terraform Troubleshooting

This document records the main problems found during the AWS deployment and how they were resolved.

## 1. ALB Returned Tomcat 404

### Symptom

```text
Target.ResponseCodeMismatch
Health checks failed with code 404
```

Local testing also returned:

```text
http://127.0.0.1:8080/login → 404
```

### Cause

Tomcat was running, but the Spring application context failed during startup.

The application could not authenticate with Amazon MQ RabbitMQ, so the `ROOT` application was not fully deployed.

### Resolution

A new RabbitMQ password was generated and used consistently in:

- The Amazon MQ broker user
- The application WAR configuration
- The EC2 runtime environment

Because Amazon MQ does not return RabbitMQ passwords after broker creation, changing the broker credentials required replacing the broker in this training environment.

---

## 2. WAR Used Environment Variable Placeholders

### Symptom

The WAR contained values such as:

```properties
jdbc.url=${JDBC_URL}
jdbc.username=${DB_USER}
jdbc.password=${DB_PASSWORD}

rabbitmq.address=${RABBITMQ_HOST:rabbitmq}
rabbitmq.port=${RABBITMQ_PORT:5672}
```

The EC2 instances did not provide these variables.

### Cause

The same generic WAR was designed for multiple environments, including Docker Compose.

It expected its backend configuration to be injected at runtime.

### Resolution

The Terraform Launch Template passes the required values into `userdata.sh`.

The user-data script creates the runtime environment before starting Tomcat.

---

## 3. Tomcat Returned 502 Bad Gateway

### Symptom

```text
HTTP/1.1 502 Bad Gateway
Target.FailedHealthChecks
```

Nothing was listening on port `8080`.

### Cause

The Tomcat systemd service ran as the `tomcat` user, but the startup script and configuration file were initially readable only by `root`.

### Resolution

The final permissions are:

```text
/etc/vprofile
root:tomcat
750

/etc/vprofile/config.b64
root:tomcat
640

/usr/local/bin/start-vprofile-tomcat
root:tomcat
750
```

Tomcat can execute the startup script and read its configuration without exposing the files publicly.

---

## 4. Base64 Invalid Input

### Symptom

Tomcat repeatedly restarted with:

```text
base64: invalid input
```

### Cause

The original parser used:

```bash
while IFS='=' read -r key encoded_value
```

Base64 values can end with `=` or `==`.

Splitting the complete line using `IFS='='` removed part of the Base64 padding.

### Resolution

The final parser reads the complete line first:

```bash
while IFS= read -r line || [ -n "$line" ]; do
  [ -z "$line" ] && continue

  key="${line%%=*}"
  encoded_value="${line#*=}"

  decoded_value="$(
    printf '%s' "$encoded_value" |
      base64 --decode
  )"

  export "$key=$decoded_value"
done < /etc/vprofile/config.b64
```

This removes only the first separator and preserves the Base64 padding.

---

## 5. Database Connection Failed

### Symptom

Creating a new user returned:

```text
GenericJDBCException: Could not open connection
```

The application log showed:

```text
Communications link failure
```

### Network Tests

The following checks succeeded:

```text
Private DNS resolution: successful
TCP port 3306: open
MariaDB CLI login: successful
Tables found: role, user, user_role
```

This proved that the problem was not caused by:

- Route 53
- Security groups
- RDS credentials
- Database availability

### JDBC Test

A direct Java JDBC test returned:

```text
Current JDBC URL: FAILED
SSL required: FAILED
SSL disabled: CONNECTED
```

The detailed error was:

```text
SSLHandshakeException:
No appropriate protocol
```

### Resolution

Database TLS was disabled for this training deployment:

```text
sslMode=DISABLED&useSSL=false
```

The final JDBC URL is similar to:

```text
jdbc:mysql://db.vprofile.internal:3306/accounts
?useUnicode=true
&characterEncoding=UTF-8
&zeroDateTimeBehavior=convertToNull
&sslMode=DISABLED
&useSSL=false
```

Production systems should use trusted certificates and encrypted database connections.

---

## 6. RabbitMQ EOFException

### Symptom

Tomcat was running, but RabbitMQ produced:

```text
java.io.EOFException
ShutdownSignalException: connection error
```

### Cause

The application attempted a plain AMQP connection to port `5671`.

Amazon MQ RabbitMQ exposes an encrypted AMQPS endpoint on port `5671`.

Using plain AMQP against an AMQPS listener caused the broker to close the connection.

### Resolution

A configurable RabbitMQ SSL property was added:

```properties
rabbitmq.ssl=${RABBITMQ_SSL:false}
```

For AWS, Terraform provides:

```text
RABBITMQ_SSL=true
RABBITMQ_PORT=5671
```

The Spring RabbitMQ configuration uses:

```text
RabbitConnectionFactoryBean
useSSL=true
```

Final validation returned:

```text
Rabbitmq initiated
Generated 2 Connections
6 Chanels 1 Exchage and 2 Que
HTTP status: 200
```

---

## 7. Auto Scaling Refresh Succeeded While the App Was Broken

### Symptom

The Instance Refresh reached:

```text
Successful
100%
```

but the ALB still returned errors.

### Cause

The Auto Scaling Group temporarily used:

```hcl
health_check_type = "EC2"
```

EC2 health checks confirm that the virtual machine is running, but they do not confirm that the application is healthy.

### Resolution

EC2 health checks were used temporarily during troubleshooting to stop replacement loops.

After the application was fixed, the final configuration was changed to:

```hcl
health_check_type         = "ELB"
health_check_grace_period = 300
```

The ELB now determines whether each Tomcat instance is healthy.

---

## 8. S3 Object Changed on Every Plan

### Symptom

Terraform repeatedly planned an update for the WAR object.

The remote S3 ETag did not match the local MD5 hash.

### Cause

Large S3 uploads can use multipart upload.

A multipart ETag is not the same as a normal file MD5 hash.

### Resolution

The S3 objects use:

```hcl
source_hash = filemd5(var.war_file_path)
```

instead of using the object ETag for local change detection.

The same approach is used for the database backup.

---

## 9. Route 53 Hosted Zone Command Failed

### Symptom

```text
NoSuchHostedZone:
No hosted zone found with ID: rrset
```

### Cause

The shell command extracted an incorrect value from the Terraform state output.

### Resolution

The hosted zone was located using the AWS CLI:

```bash
ZONE_ID="$(
  aws route53 list-hosted-zones-by-name \
    --dns-name vprofile.internal \
    --query "HostedZones[?Name=='vprofile.internal.'] | [0].Id" \
    --output text |
  sed 's|/hostedzone/||'
)"
```

The final private record was verified as:

```text
mq.vprofile.internal
  →
Amazon MQ broker endpoint
```

---

## 10. Terraform Requested Passwords During Plan

### Symptom

```text
var.db_password
Enter a value:
```

### Cause

The sensitive variables have no default values.

After clearing the shell variables, Terraform correctly requested the missing values again.

### Resolution

Provide the values through one of these methods:

```bash
export TF_VAR_db_password="..."
export TF_VAR_mq_password="..."
```

or:

```text
terraform.tfvars
```

The real `terraform.tfvars` file must never be committed.

---

## Final Validation

The completed deployment was verified using:

```text
Instance Refresh: Successful
Targets: healthy, healthy
/login: HTTP 200
/user/rabbit: HTTP 200
RDS read and write: successful
Auto Scaling health check: ELB
Grace period: 300 seconds
```

## Useful Commands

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
  --output table
```

### Check Auto Scaling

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

### Test the Application

```bash
curl -sS \
  -o /dev/null \
  -w 'Login status: %{http_code}\n' \
  "$(terraform output -raw alb_url)/login"

curl -sS \
  -o /dev/null \
  -w 'RabbitMQ status: %{http_code}\n' \
  "$(terraform output -raw alb_url)/user/rabbit"
```

### Inspect Tomcat

Connect using Systems Manager:

```bash
aws ssm start-session \
  --region us-east-1 \
  --target INSTANCE_ID
```

Then run:

```bash
sudo systemctl status tomcat
sudo journalctl -u tomcat -b --no-pager -n 200
sudo ss -lntp | grep ':8080'
curl http://127.0.0.1:8080/login
```

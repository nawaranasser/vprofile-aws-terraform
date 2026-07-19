#!/bin/bash
set -euo pipefail

dnf update -y

dnf install -y \
  java-17-amazon-corretto-headless \
  awscli \
  mariadb105 \
  tar \
  gzip

TOMCAT_VERSION="9.0.120"

id tomcat >/dev/null 2>&1 || \
useradd \
  --system \
  --home-dir /opt/tomcat \
  --shell /sbin/nologin \
  tomcat

curl -fsSL \
  "https://archive.apache.org/dist/tomcat/tomcat-9/v$${TOMCAT_VERSION}/bin/apache-tomcat-$${TOMCAT_VERSION}.tar.gz" \
  -o /tmp/tomcat.tar.gz

mkdir -p /opt/tomcat

tar -xzf /tmp/tomcat.tar.gz \
  --strip-components=1 \
  -C /opt/tomcat

rm -f /tmp/tomcat.tar.gz

rm -rf \
  /opt/tomcat/webapps/ROOT \
  /opt/tomcat/work/Catalina/localhost/ROOT

aws s3 cp \
  "s3://${artifact_bucket}/vprofile-v2.war" \
  /opt/tomcat/webapps/ROOT.war

chown -R tomcat:tomcat /opt/tomcat

install \
  -d \
  -m 750 \
  -o root \
  -g tomcat \
  /etc/vprofile

cat > /etc/vprofile/config.b64 <<EOF_CONFIG
JDBC_URL=${jdbc_url_b64}
DB_USER=${jdbc_user_b64}
DB_PASSWORD=${jdbc_password_b64}
MEMCACHED_ACTIVE_HOST=${memcached_active_host_b64}
MEMCACHED_ACTIVE_PORT=${memcached_active_port_b64}
MEMCACHED_STANDBY_HOST=${memcached_standby_host_b64}
MEMCACHED_STANDBY_PORT=${memcached_standby_port_b64}
RABBITMQ_HOST=${rabbitmq_host_b64}
RABBITMQ_PORT=${rabbitmq_port_b64}
RABBITMQ_USER=${rabbitmq_user_b64}
RABBITMQ_PASSWORD=${rabbitmq_password_b64}
RABBITMQ_SSL=${rabbitmq_ssl_b64}
EOF_CONFIG

chown root:tomcat /etc/vprofile/config.b64
chmod 640 /etc/vprofile/config.b64

cat > /usr/local/bin/start-vprofile-tomcat <<'EOF_START'
#!/bin/bash
set -euo pipefail

while IFS= read -r line || [ -n "$line" ]; do
  [ -z "$line" ] && continue

  key="$${line%%=*}"
  encoded_value="$${line#*=}"

  decoded_value="$(
    printf '%s' "$encoded_value" |
      base64 --decode
  )"

  export "$key=$decoded_value"
done < /etc/vprofile/config.b64

export JAVA_HOME="/usr/lib/jvm/java-17-amazon-corretto"
export CATALINA_HOME="/opt/tomcat"
export CATALINA_BASE="/opt/tomcat"

exec /opt/tomcat/bin/catalina.sh run
EOF_START

chown root:tomcat \
  /usr/local/bin/start-vprofile-tomcat

chmod 750 \
  /usr/local/bin/start-vprofile-tomcat

cat > /etc/systemd/system/tomcat.service <<'EOF_SERVICE'
[Unit]
Description=VProfile Apache Tomcat 9
After=network-online.target
Wants=network-online.target

[Service]
Type=simple

User=tomcat
Group=tomcat

ExecStart=/usr/local/bin/start-vprofile-tomcat

Restart=on-failure
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF_SERVICE

systemctl daemon-reload
systemctl enable --now tomcat

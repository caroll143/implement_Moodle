#!/bin/bash
set -euo pipefail
umask 077

# Instala e inicia o Docker
dnf install -y docker
systemctl enable --now docker
usermod -aG docker ec2-user

# Instala o Docker Compose v2
mkdir -p /usr/local/lib/docker/cli-plugins

curl --retry 5 -fsSL \
  https://github.com/docker/compose/releases/download/v2.32.4/docker-compose-linux-x86_64 \
  -o /usr/local/lib/docker/cli-plugins/docker-compose

chmod +x /usr/local/lib/docker/cli-plugins/docker-compose

# Configura memoria swap para auxiliar a instancia t3.micro
if [ ! -f /swapfile ]; then
  fallocate -l 2G /swapfile
  chmod 600 /swapfile
  mkswap /swapfile
  swapon /swapfile
  echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi

# Prepara o diretorio da aplicacao
mkdir -p /opt/moodle
cd /opt/moodle

# Copia o Dockerfile original do projeto
printf '%s' '${dockerfile}' | base64 -d > Dockerfile

# Obtem o DNS publico da instancia usando IMDSv2
TOKEN=$(curl -fsS -X PUT \
  http://169.254.169.254/latest/api/token \
  -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")

PUBLIC_DNS=$(curl -fsS \
  -H "X-aws-ec2-metadata-token: $TOKEN" \
  http://169.254.169.254/latest/meta-data/public-hostname)

DB_PASSWORD=$(printf '%s' '${db_password}' | base64 -d)
MOODLE_PASSWORD=$(printf '%s' '${moodle_password}' | base64 -d)

# Configura as variaveis de ambiente
cat > .env <<EOF
MOODLE_DATABASE_HOST=${db_host}
MOODLE_DATABASE_PORT_NUMBER=${db_port}
MOODLE_DATABASE_NAME=${db_name}
MOODLE_DATABASE_USER=${db_username}
MOODLE_DATABASE_PASSWORD='$DB_PASSWORD'
MOODLE_USERNAME=admin
MOODLE_PASSWORD='$MOODLE_PASSWORD'
MOODLE_SITE_NAME=Moodle Challenge
MOODLE_URL=http://$PUBLIC_DNS
EOF

chmod 600 .env

# Compose para AWS: utiliza RDS externo
cat > docker-compose.yml <<'EOF'
services:
  moodle:
    build:
      context: .
      dockerfile: Dockerfile
    restart: unless-stopped
    ports:
      - "80:80"
    env_file:
      - .env
    volumes:
      - moodle_data:/var/www/html
      - moodle_www:/var/moodledata

volumes:
  moodle_data:
  moodle_www:
EOF

# Inicia o Moodle
docker compose up -d --build

# Executa a instalacao automatica do Moodle
docker compose exec -T --user www-data moodle sh -c '
if [ ! -f /var/www/html/config.php ]; then
  php /var/www/html/admin/cli/install.php \
    --non-interactive \
    --agree-license \
    --lang=en \
    --wwwroot="$MOODLE_URL" \
    --dataroot=/var/moodledata \
    --dbtype=pgsql \
    --dbhost="$MOODLE_DATABASE_HOST" \
    --dbport="$MOODLE_DATABASE_PORT_NUMBER" \
    --dbname="$MOODLE_DATABASE_NAME" \
    --dbuser="$MOODLE_DATABASE_USER" \
    --dbpass="$MOODLE_DATABASE_PASSWORD" \
    --fullname="$MOODLE_SITE_NAME" \
    --shortname=Moodle \
    --adminuser="$MOODLE_USERNAME" \
    --adminpass="$MOODLE_PASSWORD" \
    --adminemail=admin@example.com
fi
'
# TODO: Validar a inicializacao do Moodle apos o deploy.

#!/usr/bin/env bash
set -euo pipefail

# Usage: ./setup_guacamole.sh [guac_version]
# Example: ./setup_guacamole.sh 1.5.4

GUAC_VERSION=${1:-"1.5.4"}
ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
GUAC_DIR="${ROOT_DIR}/guacamole"
DOWNLOAD_DIR="${GUAC_DIR}/download"
EXT_DIR="${GUAC_DIR}/extensions"
SQL_DIR="${GUAC_DIR}/mysql"

URL="https://downloads.apache.org/guacamole/${GUAC_VERSION}/binary/guacamole-auth-jdbc-${GUAC_VERSION}.tar.gz"
TARBALL="${DOWNLOAD_DIR}/guacamole-auth-jdbc-${GUAC_VERSION}.tar.gz"

mkdir -p "${DOWNLOAD_DIR}" "${EXT_DIR}" "${SQL_DIR}"

echo "Downloading Guacamole JDBC extension ${GUAC_VERSION}..."
if [ ! -f "${TARBALL}" ]; then
  curl -L -o "${TARBALL}" "${URL}"
else
  echo "Tarball already exists: ${TARBALL}"
fi

echo "Extracting..."
tar -xzf "${TARBALL}" -C "${DOWNLOAD_DIR}"
EXTRACTED_DIR="${DOWNLOAD_DIR}/guacamole-auth-jdbc-${GUAC_VERSION}"

if [ ! -d "${EXTRACTED_DIR}" ]; then
  echo "Extraction failed or unexpected layout" >&2
  exit 2
fi

echo "Copying MySQL JDBC extension jar to ${EXT_DIR}"
cp -v "${EXTRACTED_DIR}/mysql/guacamole-auth-jdbc-mysql-${GUAC_VERSION}.jar" "${EXT_DIR}/" 

echo "Copying MySQL schema files to ${SQL_DIR} (will be executed by MySQL container on first init)"
cp -v ${EXTRACTED_DIR}/mysql/*.sql "${SQL_DIR}/" || true

echo "Starting guac-mysql container (initialization will run SQL scripts if DB is new)"
docker compose up -d guac-mysql

echo "Waiting for MySQL to become ready..."
for i in {1..60}; do
  if docker exec guac-mysql bash -lc "mysql -u root -prootpass -e 'select 1' &>/dev/null"; then
    echo "MySQL is ready"
    break
  fi
  sleep 1
done

echo "Starting Guacamole components (guacd, daas-desktop, guacamole)"
docker compose up -d guacd daas-desktop guacamole

echo "Done. Guacamole should be available at http://localhost:8090/guacamole (default demo/demo until JDBC users are configured)"

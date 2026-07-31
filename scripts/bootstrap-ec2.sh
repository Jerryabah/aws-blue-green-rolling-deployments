#!/usr/bin/env bash

set -Eeuo pipefail

readonly LOG_FILE="/var/log/golden-touch-bootstrap.log"
readonly INSTALL_DIR="/opt/golden-touch-app"
readonly ENV_FILE="/etc/golden-touch-app.env"
readonly SERVICE_FILE="/etc/systemd/system/golden-touch-app.service"
readonly APP_USER="golden-touch"
readonly APP_GROUP="golden-touch"

APP_REPO_URL="${APP_REPO_URL:-https://github.com/Jerryabah/aws-blue-green-rolling-deployments.git}"
APP_GIT_REF="${APP_GIT_REF:-main}"
APP_NAME="${APP_NAME:-Golden Touch Deployment Portal}"
APP_VERSION="${APP_VERSION:-v1.0.0}"
APP_ENVIRONMENT="${APP_ENVIRONMENT:-Blue}"
RELEASE_MESSAGE="${RELEASE_MESSAGE:-Initial production release}"

exec > >(tee -a "${LOG_FILE}" | logger -t golden-touch-bootstrap -s 2>/dev/console) 2>&1

trap 'echo "ERROR: Bootstrap failed at line ${LINENO}."' ERR

if [[ "${EUID}" -ne 0 ]]; then
    echo "ERROR: This script must run as root."
    exit 1
fi

echo "Starting Golden Touch application bootstrap."
echo "Environment: ${APP_ENVIRONMENT}"
echo "Version: ${APP_VERSION}"
echo "Git reference: ${APP_GIT_REF}"

echo "Installing operating-system dependencies."

dnf install -y \
    curl \
    git \
    python3.11 \
    python3.11-pip

if ! getent group "${APP_GROUP}" >/dev/null 2>&1; then
    echo "Creating the application service group."

    groupadd \
        --system \
        "${APP_GROUP}"
fi

if ! id "${APP_USER}" >/dev/null 2>&1; then
    echo "Creating the application service account."

    useradd \
        --system \
        --gid "${APP_GROUP}" \
        --create-home \
        --home-dir "/home/${APP_USER}" \
        --shell /sbin/nologin \
        "${APP_USER}"
fi

if [[ -d "${INSTALL_DIR}/.git" ]]; then
    echo "Updating the existing application checkout."

    git -C "${INSTALL_DIR}" fetch \
        --depth 1 \
        origin \
        "${APP_GIT_REF}"

    git -C "${INSTALL_DIR}" checkout \
        --force \
        FETCH_HEAD
elif [[ -e "${INSTALL_DIR}" ]]; then
    echo "ERROR: ${INSTALL_DIR} exists but is not a Git repository."
    exit 1
else
    echo "Cloning the application repository."

    git clone \
        --branch "${APP_GIT_REF}" \
        --depth 1 \
        "${APP_REPO_URL}" \
        "${INSTALL_DIR}"
fi

echo "Creating the Python virtual environment."

python3.11 -m venv "${INSTALL_DIR}/.venv"

"${INSTALL_DIR}/.venv/bin/python" -m pip install \
    --upgrade \
    pip

"${INSTALL_DIR}/.venv/bin/pip" install \
    --requirement \
    "${INSTALL_DIR}/requirements.txt"

echo "Retrieving EC2 instance metadata using IMDSv2."

METADATA_TOKEN="$(
    curl \
        --silent \
        --show-error \
        --fail \
        --connect-timeout 2 \
        --max-time 5 \
        --request PUT \
        --header "X-aws-ec2-metadata-token-ttl-seconds: 21600" \
        "http://169.254.169.254/latest/api/token" \
        || true
)"

INSTANCE_ID="Unavailable"
AVAILABILITY_ZONE="Unavailable"

if [[ -n "${METADATA_TOKEN}" ]]; then
    INSTANCE_ID="$(
        curl \
            --silent \
            --show-error \
            --fail \
            --connect-timeout 2 \
            --max-time 5 \
            --header "X-aws-ec2-metadata-token: ${METADATA_TOKEN}" \
            "http://169.254.169.254/latest/meta-data/instance-id" \
            || echo "Unavailable"
    )"

    AVAILABILITY_ZONE="$(
        curl \
            --silent \
            --show-error \
            --fail \
            --connect-timeout 2 \
            --max-time 5 \
            --header "X-aws-ec2-metadata-token: ${METADATA_TOKEN}" \
            "http://169.254.169.254/latest/meta-data/placement/availability-zone" \
            || echo "Unavailable"
    )"
fi

DEPLOYMENT_TIME="$(date -u '+%Y-%m-%d %H:%M:%S UTC')"

echo "Writing the application environment configuration."

install \
    --owner root \
    --group root \
    --mode 0600 \
    /dev/null \
    "${ENV_FILE}"

{
    printf 'APP_NAME="%s"\n' "${APP_NAME}"
    printf 'APP_VERSION="%s"\n' "${APP_VERSION}"
    printf 'DEPLOYMENT_ENV="%s"\n' "${APP_ENVIRONMENT}"
    printf 'INSTANCE_ID="%s"\n' "${INSTANCE_ID}"
    printf 'AVAILABILITY_ZONE="%s"\n' "${AVAILABILITY_ZONE}"
    printf 'RELEASE_MESSAGE="%s"\n' "${RELEASE_MESSAGE}"
    printf 'DEPLOYMENT_TIME="%s"\n' "${DEPLOYMENT_TIME}"
} > "${ENV_FILE}"

echo "Installing the systemd service."

install \
    --owner root \
    --group root \
    --mode 0644 \
    "${INSTALL_DIR}/deployment/golden-touch-app.service" \
    "${SERVICE_FILE}"

chown -R "${APP_USER}:${APP_GROUP}" "${INSTALL_DIR}"

systemctl daemon-reload
systemctl enable golden-touch-app.service
systemctl restart golden-touch-app.service

echo "Waiting for the application health check."

for attempt in $(seq 1 12); do
    if curl \
        --silent \
        --show-error \
        --fail \
        "http://127.0.0.1:8000/health"
    then
        echo
        echo "Application bootstrap completed successfully."
        exit 0
    fi

    echo "Health check attempt ${attempt} failed. Retrying in 5 seconds."
    sleep 5
done

echo "ERROR: Application did not become healthy."

systemctl status golden-touch-app.service \
    --no-pager \
    || true

journalctl \
    --unit golden-touch-app.service \
    --no-pager \
    --lines 50 \
    || true

exit 1
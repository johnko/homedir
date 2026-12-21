#!/usr/bin/env bash
set -euo pipefail

ACTION="${1:-install}"
CHANNEL="2026.1/beta"
VAULT_DIR="$HOME/.sunbeam-vault"
UNSEAL_KEY_FILE="$VAULT_DIR/unseal-key-1"
ROOT_TOKEN_FILE="$VAULT_DIR/root-token"

if ! command -v snap; then
  echo "ERROR: snap not found"
  exit 1
fi

unseal_vault() {
  if [[ ! -f "$UNSEAL_KEY_FILE" ]]; then
    echo "ERROR: Unseal key file not found at $UNSEAL_KEY_FILE" >&2
    exit 1
  fi
  sg snap_daemon -c "
    set -euxo pipefail
    cat \"$UNSEAL_KEY_FILE\" | sunbeam vault unseal -
  "
}

set -x

if [[ "$ACTION" == "install" ]]; then
  # snap info openstack

  # 1. Install Sunbeam directly on the target channel
  sudo snap install openstack --channel="$CHANNEL"

  # 2. Prepare the machine
  sunbeam prepare-node-script --bootstrap | bash -x

  # 3. Bootstrap, configure, enable Vault + Barbican, and create encrypted volume type
  sg snap_daemon -c "
    set -euxo pipefail

    sunbeam cluster bootstrap --accept-defaults --role control,compute,storage
    sunbeam configure --accept-defaults --openrc demo-openrc

    # Enable and initialize Vault (1 key share, threshold 1)
    sunbeam enable vault
    mkdir -p \"$VAULT_DIR\"
    chmod 700 \"$VAULT_DIR\"

    INIT_OUT=\$(sunbeam vault init 1 1)
    echo \"\$INIT_OUT\" | awk '/Unseal keys:/{getline; print \$1}' > \"$UNSEAL_KEY_FILE\"
    echo \"\$INIT_OUT\" | awk '/Root token:/{print \$NF}' > \"$ROOT_TOKEN_FILE\"
    chmod 600 \"$UNSEAL_KEY_FILE\" \"$ROOT_TOKEN_FILE\"

    # Unseal Vault and authorize the Vault charm
    cat \"$UNSEAL_KEY_FILE\" | sunbeam vault unseal -
    cat \"$ROOT_TOKEN_FILE\" | sunbeam vault authorize-charm -

    # Enable Secrets (Barbican) to wire up Cinder & Nova encryption
    sunbeam enable secrets

    # Create encrypted Cinder volume type as admin
    sunbeam openrc > admin-openrc
    source admin-openrc

    openstack role add --user demo --project demo creator || true
    openstack volume type create luks-encrypted
    openstack volume type set luks-encrypted \
      --encryption-provider luks \
      --encryption-cipher aes-xts-plain64 \
      --encryption-key-size 256 \
      --encryption-control-location front-end
  "

  # 4. Optional: launch a test instance
  # sg snap_daemon -c "sunbeam launch ubuntu --name test"

elif [[ "$ACTION" == "upgrade" ]]; then
  # 1. Unhold (ignore error if not held) and refresh snap
  sudo snap unhold openstack || true
  sudo snap refresh openstack --channel="$CHANNEL"

  sg snap_daemon -c "
    set -euxo pipefail
    sunbeam cluster refresh k8s
    sunbeam cluster refresh vault
  "

  unseal_vault

  sg snap_daemon -c "
    set -euxo pipefail
    sunbeam cluster refresh mysql
    sunbeam cluster refresh ingress
    sunbeam cluster refresh
  "
elif [[ "$ACTION" == "unseal" ]]; then
  unseal_vault
else
  echo "Usage: $0 [install|upgrade|unseal]" >&2
  exit 1
fi

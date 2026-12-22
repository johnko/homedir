#!/usr/bin/env bash
set -euo pipefail

ACTION="${1:-install}"
CHANNEL="2026.1/beta"
OSD_DEVICE="/dev/nvme0n1p4"
MANIFEST_FILE="$HOME/sunbeam-manifest.yaml"
VAULT_DIR="$HOME/sunbeam-vault"
UNSEAL_KEY_FILE="$VAULT_DIR/unseal-key-1"
ROOT_TOKEN_FILE="$VAULT_DIR/root-token"

# snap info openstack

if ! command -v snap >/dev/null 2>&1; then
  echo "ERROR: snap not found" >&2
  exit 1
fi

unseal_vault() {
  if [[ ! -f "$UNSEAL_KEY_FILE" ]]; then
    echo "ERROR: Unseal key file not found at $UNSEAL_KEY_FILE" >&2
    exit 1
  fi
  sg snap_daemon -c "
    set -euxo pipefail
    sunbeam vault unseal < \"$UNSEAL_KEY_FILE\"
  "
}

check_status() {
  set +x
  echo "=== Snap Channel ==="
  snap list openstack || true

  echo -e "\n=== Sunbeam Cluster ==="
  sg snap_daemon -c "sunbeam cluster list" || true

  echo -e "\n=== MicroCeph & Ceph ==="
  sudo microceph disk list || true
  sudo ceph -s || true

  echo -e "\n=== Kubernetes (openstack namespace) ==="
  sudo k8s status || true
  sudo k8s kubectl get pods -n openstack || true

  echo -e "\n=== Juju OpenStack Model ==="
  juju status -m openstack --color || true

  echo -e "\n=== Vault Status ==="
  juju status -m openstack vault --color || true

  if [[ -f "$HOME/admin-openrc" ]]; then
    echo -e "\n=== Cinder Volume Types ==="
    (
      source "$HOME/admin-openrc"
      openstack volume type list || true
    )
  fi
}

destroy_cluster() {
  sudo snap remove --purge openstack juju microceph microovn k8s openstack-hypervisor || true

  # Clean up leftover Juju host agents and state
  sudo systemctl stop 'jujud-*' 2>/dev/null || true
  sudo systemctl disable 'jujud-*' 2>/dev/null || true
  sudo rm -f /etc/systemd/system/jujud-* /lib/systemd/system/jujud-*
  sudo systemctl daemon-reload
  sudo rm -rf /var/lib/juju /var/log/juju /run/juju

  # Clean up leftover LXD Juju controller container and trust certificate
  if command -v lxc >/dev/null 2>&1; then
    for c in $(lxc list --format csv -c n | grep '^juju-' || true); do
      lxc delete --force "$c" || true
    done
    for f in $(lxc config trust list --format csv | awk -F, '$2=="juju"{print $4}' || true); do
      lxc config trust remove "$f" || true
    done
  fi

  rm -rf "$HOME/.local/share/openstack" "$HOME/.local/share/juju" "$MANIFEST_FILE"
  if [[ -b "$OSD_DEVICE" ]]; then
    sudo wipefs -a "$OSD_DEVICE" || true
  fi
}

set -x

if [[ "$ACTION" == "status" ]]; then
  check_status

elif [[ "$ACTION" == "destroy" ]]; then
  destroy_cluster

elif [[ "$ACTION" == "install" ]]; then
  # 1. Install or refresh Sunbeam to the target channel
  if snap list openstack >/dev/null 2>&1; then
    sudo snap refresh openstack --channel="$CHANNEL"
  else
    sudo snap install openstack --channel="$CHANNEL"
  fi

  # 2. Prepare the machine
  sunbeam prepare-node-script --bootstrap | bash -x

  # 3. Generate deployment manifest pinning MicroCeph to /dev/nvme0n1p4 and 26.04 charm channels
  NODE_FQDN="$(hostname -f)"
  cat <<EOF > "$MANIFEST_FILE"
core:
  config:
    microceph_config:
      $NODE_FQDN:
        osd_devices:
          - $OSD_DEVICE
  software:
    charms:
      role-distributor:
        channel: latest/beta
      rabbitmq-k8s:
        channel: 4.0/beta
EOF

  # 4. Bootstrap with manifest, configure, enable Vault + Barbican, and create encrypted volume type
  sg snap_daemon -c "
    set -euxo pipefail

    sunbeam cluster bootstrap --accept-defaults --role control,compute,storage --manifest \"$MANIFEST_FILE\"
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
    sunbeam vault unseal < \"$UNSEAL_KEY_FILE\"
    sunbeam vault authorize-charm < \"$ROOT_TOKEN_FILE\"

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

  # 5. Optional: launch a test instance
  # sg snap_daemon -c "sunbeam launch ubuntu --name test"

elif [[ "$ACTION" == "upgrade" ]]; then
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
  echo "Usage: $0 [install|upgrade|unseal|status|destroy]" >&2
  exit 1
fi

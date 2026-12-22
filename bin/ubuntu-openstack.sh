#!/usr/bin/env bash
set -euo pipefail

ACTION="${1:-install}"
CHANNEL="2026.1/beta"
OSD_DEVICE="/dev/nvme0n1p4"
MANIFEST_FILE="$HOME/sunbeam-manifest.yaml"
VAULT_DIR="$HOME/sunbeam-vault"
UNSEAL_KEY_FILE="$VAULT_DIR/unseal-key-1"
ROOT_TOKEN_FILE="$VAULT_DIR/root-token"
ADMIN_RC="$HOME/admin-openrc"
DEMO_RC="$HOME/demo-openrc"

# snap info openstack

if ! command -v snap >/dev/null 2>&1; then
  echo "ERROR: snap not found" >&2
  exit 1
fi

unseal_vault() {
  if [[ ! -s "$UNSEAL_KEY_FILE" ]]; then
    echo "ERROR: Unseal key file not found or empty at $UNSEAL_KEY_FILE" >&2
    exit 1
  fi
  local UNSEAL_KEY
  UNSEAL_KEY="$(<"$UNSEAL_KEY_FILE")"
  sg snap_daemon -c "
    set -euxo pipefail
    sunbeam vault unseal \"$UNSEAL_KEY\"
  "
  sudo k8s kubectl exec -n openstack vault-0 -c vault -- vault operator unseal -address=https://127.0.0.1:8200 -tls-skip-verify "$UNSEAL_KEY"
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

  if [[ -f "$ADMIN_RC" ]]; then
    echo -e "\n=== Cinder Volume Types ==="
    (
      source "$ADMIN_RC"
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

  rm -rf "$HOME/.local/share/openstack" "$HOME/.local/share/juju" "$MANIFEST_FILE" "$VAULT_DIR" "$ADMIN_RC" "$DEMO_RC"
  if [[ -b "$OSD_DEVICE" ]]; then
    sudo wipefs -a "$OSD_DEVICE" || true
    sudo blkdiscard -f "$OSD_DEVICE" 2>/dev/null || sudo dd if=/dev/zero of="$OSD_DEVICE" bs=1M count=100 status=none || true
  fi
}

restart_clusterd() {
  sudo systemctl status snap.openstack.clusterd.service || sudo systemctl start snap.openstack.clusterd.service
}

set -x

if [[ "$ACTION" == "status" ]]; then
  restart_clusterd
  check_status

elif [[ "$ACTION" == "destroy" ]]; then
  destroy_cluster

elif [[ "$ACTION" == "install" ]]; then
  # 1. Install or refresh Sunbeam only if not already on the target channel
  CURRENT_TRACK=$(snap list openstack 2>/dev/null | awk 'NR==2{print $4}' || true)
  if [[ -z "$CURRENT_TRACK" ]]; then
    sudo snap install openstack --channel="$CHANNEL"
  elif [[ "$CURRENT_TRACK" != "$CHANNEL" ]]; then
    sudo snap refresh openstack --channel="$CHANNEL"
  fi

  # 2. Prepare the machine only if the Juju localhost controller isn't already bootstrapped
  if ! juju controllers --format json 2>/dev/null | grep -q '"sunbeam-controller"'; then
    sunbeam prepare-node-script --bootstrap | bash -x
  fi

  # 3. Generate deployment manifest (always safe to overwrite)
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

  # 4. Run idempotent bootstrap, configure, Vault + Barbican, and Cinder volume type
  sg snap_daemon -c "
    set -euxo pipefail

    # Bootstrap is Terraform-backed and naturally resumable
    sunbeam cluster bootstrap --accept-defaults --role control,compute,storage --manifest \"$MANIFEST_FILE\"

    # Configure cloud (idempotent; regenerates demo-openrc)
    sunbeam configure --accept-defaults --openrc \"$DEMO_RC\"

    # Enable Vault (idempotent)
    sunbeam enable vault

    # Initialize Vault only once (if unseal key doesn't already exist)
    if [[ ! -s \"$UNSEAL_KEY_FILE\" || ! -s \"$ROOT_TOKEN_FILE\" ]]; then
      mkdir -p \"$VAULT_DIR\"
      chmod 700 \"$VAULT_DIR\"

      INIT_OUT=\$(sunbeam vault init 1 1)
      echo \"\$INIT_OUT\" | awk '/Unseal keys:/{getline; print \$1}' > \"$UNSEAL_KEY_FILE\"
      echo \"\$INIT_OUT\" | awk '/Root token:/{print \$NF}' > \"$ROOT_TOKEN_FILE\"
      chmod 600 \"$UNSEAL_KEY_FILE\" \"$ROOT_TOKEN_FILE\"
    fi

    # Unseal Vault (safe to run even if already unsealed) and authorize charm
    UNSEAL_KEY=\$(<\"$UNSEAL_KEY_FILE\")
    ROOT_TOKEN=\$(<\"$ROOT_TOKEN_FILE\")
    sunbeam vault unseal \"\$UNSEAL_KEY\" || true
    sunbeam vault authorize-charm \"\$ROOT_TOKEN\"

    # Enable Secrets / Barbican (idempotent)
    sunbeam enable secrets

    # Create encrypted Cinder volume type only if it doesn't exist yet
    sunbeam openrc > \"$ADMIN_RC\"
    source \"$ADMIN_RC\"

    openstack role add --user demo --project demo creator || true
    if ! openstack volume type show luks-encrypted >/dev/null 2>&1; then
      openstack volume type create luks-encrypted
      openstack volume type set luks-encrypted \
        --encryption-provider luks \
        --encryption-cipher aes-xts-plain64 \
        --encryption-key-size 256 \
        --encryption-control-location front-end
    fi
  "

  # 5. Optional: launch a test instance
  # sg snap_daemon -c "sunbeam launch ubuntu --name test"

  set +x
  echo "Complete"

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
  restart_clusterd
  unseal_vault
  sudo snap restart microceph

else
  echo "Usage: $0 [install|upgrade|unseal|status|destroy]" >&2
  exit 1
fi

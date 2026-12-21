#!/usr/bin/env bash
set -euo pipefail

ACTION="${1:-install}"
CHANNEL="2026.1/beta"

if ! command -v snap; then
  echo "ERROR: snap not found"
  exit 1
fi

set -x

if [[ "$ACTION" == "install" ]]; then
  # snap info openstack

  # 1. Install Sunbeam directly on the target channel
  sudo snap install openstack --channel="$CHANNEL"

  # 2. Prepare the machine
  sunbeam prepare-node-script --bootstrap | bash -x

  # 3 & 4. Run bootstrap and configure inside the snap_daemon group context
  sg snap_daemon -c "
    set -euxo pipefail
    sunbeam cluster bootstrap --accept-defaults --role control,compute,storage
    sunbeam configure --accept-defaults --openrc demo-openrc
  "

  # 5. Start using OpenStack
  # sg snap_daemon -c "sunbeam launch ubuntu --name test"

elif [[ "$ACTION" == "upgrade" ]]; then
  # 1. Unhold (ignore error if not held) and refresh snap
  sudo snap unhold openstack || true
  sudo snap refresh openstack --channel="$CHANNEL"

  # 2. Refresh cluster components in strict dependency order
  sunbeam cluster refresh k8s
  sunbeam cluster refresh vault
  sunbeam cluster refresh mysql
  sunbeam cluster refresh ingress
  sunbeam cluster refresh
else
  echo "Usage: $0 [install|upgrade]" >&2
  exit 1
fi

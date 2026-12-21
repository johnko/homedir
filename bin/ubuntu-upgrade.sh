#!/usr/bin/env bash
set -euo pipefail

if ! command -v apt; then
  echo "ERROR: apt not found"
  exit 1
fi

set -x

sudo apt update

sudo apt list --upgradable

sudo apt upgrade

sudo apy full-upgrade

sudo apt autoremove

#!/usr/bin/env bash
set -euo pipefail

set -x

sudo killall -HUP WindowServer
sudo pkill screensharingd

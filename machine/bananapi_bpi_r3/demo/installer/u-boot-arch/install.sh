#!/bin/sh
# SPDX-License-Identifier: GPL-2.0
set -e
cd "$(dirname "$0")"
. ./machine.conf
[ "${platform:-}" = arm64-bananapi_bpi_r3-r0 ]
[ "$(onie-sysinfo -p)" = "$platform" ]
. /lib/onie/r3-storage
r3_on_sd rw r3_install "demo-$platform.itb"

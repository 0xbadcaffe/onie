#!/bin/sh
# SPDX-License-Identifier: GPL-2.0
# Only an SD primary can acknowledge an attempt. The fallback must keep
# the marker until the operator explicitly installs a replacement.
if [ "$1" = start ] && grep -qw r3_trial=1 /proc/cmdline; then
    . /lib/onie/r3-storage
    if ! r3_confirm_boot; then
        echo 'ONIE boot unconfirmed. Discovery disabled. Reboot for recovery.' >/dev/console
        exit 1
    fi
fi
exec /etc/init.d/discover.sh "$@"

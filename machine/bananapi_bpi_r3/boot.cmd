# SPDX-License-Identifier: GPL-2.0
# Only data bytes select modes. Never import a text environment from the NOS.
setenv r3_reason rescue
setenv r3_addr 0x58000000
setenv r3_guard failed
# Keep the marker allocated. U-Boot does not update FAT32 FSInfo when
# allocating a cluster. Only an exact clean byte permits a normal boot.
# Read one extra byte to distinguish C from a longer file starting with C.
# Keep the whole condition on one line for U-Boot's legacy shell.
if fatload mmc 0:5 0x50000000 r3.try 2 && test "${filesize}" = 1 && itest.b *0x50000000 == 0x43; then
    setenv r3_guard
    # Check complete LF-terminated records as little-endian words.
    # Read one byte beyond "install\n" to reject trailing data. Missing,
    # truncated or unknown modes keep the rescue default.
    if fatload mmc 0:5 0x50000000 mode 9; then
        # install\n
        if test "${filesize}" = 8 && itest.l *0x50000000 == 0x74736e69 && itest.l *0x50000004 == 0x0a6c6c61; then
            setenv r3_reason install
        fi
        # update\n
        if test "${filesize}" = 7 && itest.l *0x50000000 == 0x61647075 && itest.w *0x50000004 == 0x6574 && itest.b *0x50000006 == 0x0a; then
            setenv r3_reason update
        fi
        # x\n (uninstall)
        if test "${filesize}" = 2 && itest.w *0x50000000 == 0x0a78; then
            setenv r3_reason uninstall
        fi
        # nos\n
        if test "${filesize}" = 4 && itest.l *0x50000000 == 0x0a736f6e; then
            if fatload mmc 0:5 ${r3_addr} nos.itb 0x4000000; then
                setenv bootargs console=ttyS0,115200n8 dhcp=wan boot_env=sd boot_reason=nos
                bootm ${r3_addr}#bananapi_bpi_r3
            fi
        fi
    fi
    # A fresh volume has no earlier ONIE image. Once an updater has
    # saved one, persist and read back a one-byte marker before handoff.
    if fatsize mmc 0:5 previous.itb; then
        setenv r3_guard failed
        mw.b 0x50000000 0x54 1
        if fatwrite mmc 0:5 0x50000000 r3.try 1; then
            mw.b 0x50000000 0 1
            if fatload mmc 0:5 0x50000000 r3.try 2 && test "${filesize}" = 1 && itest.b *0x50000000 == 0x54; then
                setenv r3_guard r3_trial=1
            fi
        fi
    fi
else
    echo Unconfirmed ONIE boot - selecting recovery
fi
if test "${r3_guard}" != failed; then
    setenv bootargs console=ttyS0,115200n8 dhcp=wan boot_env=sd boot_reason=${r3_reason} panic=10 ${r3_guard} r3_fixed=1
    if fatload mmc 0:5 ${r3_addr} onie.itb 0x4000000 && iminfo ${r3_addr}; then
        bootm ${r3_addr}#bananapi_bpi_r3
    fi
fi
setenv bootargs console=ttyS0,115200n8 dhcp=wan boot_env=recovery boot_reason=rescue r3_fixed=1
if fatload mmc 0:5 ${r3_addr} previous.itb 0x4000000 && iminfo ${r3_addr}; then
    bootm ${r3_addr}#bananapi_bpi_r3
fi
echo No bootable ONIE fallback - use serial recovery

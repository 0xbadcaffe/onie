# SPDX-License-Identifier: GPL-2.0
# Only data bytes select modes. Never import a text environment from the NOS.
setenv r3_reason rescue
setenv r3_addr 0x58000000
setenv r3_guard
if fatsize mmc 0:5 r3.try; then
    # The previous primary boot did not reach ONIE userspace. Even if it
    # rewrote mode, do not repeat discovery, uninstall or boot a NOS.
    echo Unconfirmed ONIE boot - selecting recovery
    setenv r3_guard failed
else
    if fatload mmc 0:5 0x50000000 mode 1 && test "${filesize}" = 1; then
        if itest.b *0x50000000 == 0x69; then setenv r3_reason install; fi
        if itest.b *0x50000000 == 0x75; then setenv r3_reason update; fi
        if itest.b *0x50000000 == 0x78; then setenv r3_reason uninstall; fi
        if itest.b *0x50000000 == 0x6e; then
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
            if fatload mmc 0:5 0x50000000 r3.try 1 && itest.b *0x50000000 == 0x54; then
                setenv r3_guard r3_trial=1
            fi
        fi
    fi
fi
if test "${r3_guard}" != failed; then
    setenv bootargs console=ttyS0,115200n8 dhcp=wan boot_env=sd boot_reason=${r3_reason} panic=10 ${r3_guard}
    if fatload mmc 0:5 ${r3_addr} onie.itb 0x4000000 && iminfo ${r3_addr}; then
        bootm ${r3_addr}#bananapi_bpi_r3
    fi
fi
setenv bootargs console=ttyS0,115200n8 dhcp=wan boot_env=recovery boot_reason=rescue
if fatload mmc 0:5 ${r3_addr} previous.itb 0x4000000 && iminfo ${r3_addr}; then
    bootm ${r3_addr}#bananapi_bpi_r3
fi
echo No bootable ONIE fallback - use serial recovery

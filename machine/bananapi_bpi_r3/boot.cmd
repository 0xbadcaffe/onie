# SPDX-License-Identifier: GPL-2.0
# Only data bytes select modes. Never import a text environment from the NOS.
setenv r3_reason rescue
setenv r3_addr 0x58000000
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
setenv bootargs console=ttyS0,115200n8 dhcp=wan boot_env=sd boot_reason=${r3_reason}
if fatload mmc 0:5 ${r3_addr} onie.itb 0x4000000 && iminfo ${r3_addr}; then
    bootm ${r3_addr}#bananapi_bpi_r3
fi
setenv bootargs console=ttyS0,115200n8 dhcp=wan boot_env=recovery boot_reason=rescue
if fatload mmc 0:5 ${r3_addr} previous.itb 0x4000000; then
    bootm ${r3_addr}#bananapi_bpi_r3
fi

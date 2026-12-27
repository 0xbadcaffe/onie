# SPDX-License-Identifier: GPL-2.0
# Banana Pi BPI-R3 (MT7986A) with microSD and an existing U-Boot.
ONIE_ARCH = armv8a
SWITCH_ASIC_VENDOR = none
VENDOR_REV ?= 0
ifneq ($(VENDOR_REV),0)
  $(error Unsupported BPI-R3 revision $(VENDOR_REV))
endif
MACHINE_REV = 0
UBOOT_ENABLE = no
KERNEL_LOAD_ADDRESS = 0x44000000
KERNEL_ENTRY_POINT = 0x44000000
FDT_LOAD_ADDRESS = 0x48000000
KERNEL_DTB = mediatek/mt7986a-bananapi-bpi-r3.dtb
KERNEL_DTB_PATH = dts/$(KERNEL_DTB)

# Keep the board's SPL, firmware and U-Boot. The updater carries only the FIT.
override ROOTFS_ARCH = u-boot-arch
MTDUTILS_ENABLE = no
I2CTOOLS_ENABLE = no
ONIE_BIN_PACKER = $(MACHINEDIR)/make-sd-image

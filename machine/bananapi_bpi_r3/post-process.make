# SPDX-License-Identifier: GPL-2.0
# The arm64 kernel's 'all' target also builds the upstream SD overlay.
R3_DTS = $(LINUX_BOOTDIR)/dts/mediatek
R3_DTB = $(MBUILDDIR)/board.dtb
R3_FIT_DEPS = $(R3_DTB) $(MACHINEDIR)/fit.its $(MACHINEDIR)/make-fit $(MACHINEDIR)/verify-fit
R3_BOOT = $(MBUILDDIR)/boot.scr
R3_DEMO = $(IMAGEDIR)/demo-$(PLATFORM).itb
R3_INSTALLER = $(IMAGEDIR)/onie-installer-$(PLATFORM)

$(LINUXDIR)/.config: $(MACHINEDIR)/kernel/config

# Missing built-ins leave ONIE without a usable network or storage path.
$(STAMPDIR)/r3-builtins: $(LINUXDIR)/.config $(MACHINEDIR)/post-process.make
	$(Q) for opt in NET_MEDIATEK_SOC NET_DSA NET_DSA_MT7530_MDIO \
		MEDIATEK_GE_PHY MMC_MTK VFAT_FS SENSORS_PWM_FAN MTK_SOC_THERMAL; do \
		grep -qx "CONFIG_$$opt=y" $< || { echo "Missing built-in $$opt"; exit 1; }; done
	$(Q) touch $@
$(KERNEL_BUILD_STAMP): $(STAMPDIR)/r3-builtins

# On warm boots the shared switch IRQ can stop reporting link changes.
# Select phylib polling in the final tree. DT overlays cannot remove a
# property from their base tree. Both FITs use this exact same DTB.
$(R3_DTB): $(KERNEL_INSTALL_STAMP) $(MACHINEDIR)/onie.dtso $(MACHINEDIR)/post-process.make
	$(Q) dtc -@ -I dts -O dtb -o $@.dtbo $(MACHINEDIR)/onie.dtso
	$(Q) fdtoverlay -i $(IMAGEDIR)/$(MACHINE_PREFIX).dtb -o $@.tmp \
		$(R3_DTS)/mt7986a-bananapi-bpi-r3-sd.dtbo $@.dtbo
	$(Q) fdtput -d $@.tmp "$$(fdtget $@.tmp /__symbols__ switch)" \
		interrupt-controller '#interrupt-cells' interrupt-parent interrupts
	$(Q) test "$$(fdtget $@.tmp /soc/mmc@11230000 status)" = okay
	$(Q) for p in 0 1 2 3 4; do \
		port=$$(fdtget $@.tmp /__symbols__ switch)/ports/port@$$p; \
		test "$$(fdtget -d okay $@.tmp $$port status)" = okay || exit 1; done
	$(Q) mv $@.tmp $@

$(ITB_IMAGE): $(R3_FIT_DEPS) $(SYSROOT_CPIO_XZ)
	$(Q) $(MACHINEDIR)/make-fit $(KERNEL_VMLINUZ) $(R3_DTB) $(SYSROOT_CPIO_XZ) $@

$(R3_BOOT): $(MACHINEDIR)/boot.cmd | $(TREE_STAMP)
	$(Q) mkimage -A arm64 -T script -C none -n 'BPI-R3 ONIE' -d $< $@

$(IMAGE_BIN_STAMP): $(R3_BOOT)
# The running rescue FIT may predate guarded boots. The updater must
# carry its own storage code to preserve a working previous.itb.
R3_STORAGE = $(MACHINEDIR)/rootconf/sysroot-lib-onie/r3-storage
UPDATER_IMAGE_PARTS = $(UPDATER_ITB) $(MBUILDDIR)/onie.sha256 $(R3_STORAGE)
$(MBUILDDIR)/onie.sha256: $(UPDATER_ITB) $(R3_STORAGE) $(MACHINEDIR)/post-process.make
	$(Q) cd $(MBUILDDIR) && sha256sum onie.itb > $@
	$(Q) cd $(dir $(R3_STORAGE)) && sha256sum r3-storage >> $@
$(IMAGE_UPDATER_STAMP): $(MBUILDDIR)/onie.sha256 $(MACHINEDIR)/installer/install-platform

# The in-tree demo uses the same DT and RAM layout as the ONIE kernel.
$(R3_DEMO): $(R3_FIT_DEPS) $(MBUILDDIR)/demo.initrd
	$(Q) $(MACHINEDIR)/make-fit $(KERNEL_VMLINUZ) $(R3_DTB) $(MBUILDDIR)/demo.initrd $@

$(MBUILDDIR)/demo.sha256: $(R3_DEMO)
	$(Q) cd $(IMAGEDIR) && sha256sum $(notdir $(R3_DEMO)) > $@

DEMO_IMAGE_PARTS = $(R3_DEMO) $(MBUILDDIR)/demo.sha256
DEMO_IMAGE_PARTS_COMPLETE = $(DEMO_IMAGE_PARTS)
DEMO_ARCH_BINS = $(DEMO_OS_BIN)
override DEMO_INSTALLER_DIR = $(MACHINEDIR)/demo/installer

$(R3_INSTALLER): $(IMAGEDIR)/demo-installer-$(PLATFORM).bin
	$(Q) cp $< $@
PLATFORM_IMAGE_COMPLETE += $(R3_INSTALLER)

# Replace the demo's NOR-only reboot helpers with SD boot-mode requests.
$(MBUILDDIR)/demo.initrd: $(STAMPDIR)/r3-demo-commands
$(STAMPDIR)/r3-demo-commands: $(STAMPDIR)/demo-sysroot-complete $(MACHINEDIR)/demo/command
	$(Q) for mode in install rescue update uninstall; do \
		cp $(MACHINEDIR)/demo/command $(MBUILDDIR)/demo-sysroot/bin/$$mode || exit 1; done
	$(Q) touch $@

obj-m := panel-sitronix-st7701.o

KDIR := /lib/modules/$(shell uname -r)/build
PWD  := $(shell pwd)

PANEL_DTS := nhd21-panel-overlay
CTP_DTS := nhd21-ft3427

MODCONF := /etc/modules-load.d/nhd21.conf
CONFIG := /boot/firmware/config.txt

all:
	$(MAKE) -C $(KDIR) M=$(PWD) modules

clean:
	$(MAKE) -C $(KDIR) M=$(PWD) clean

install: all
	$(MAKE) -C $(KDIR) M=$(PWD) modules
	sudo $(MAKE) -C $(KDIR) M=$(PWD) modules_install
	sudo depmod -a $(shell uname -r)

	sudo dtc -@ -I dts -O dtb -o $(PANEL_DTS).dtbo $(PANEL_DTS).dts
	sudo cp $(PANEL_DTS).dtbo /boot/firmware/overlays/

	sudo dtc -@ -I dts -O dtb -o $(CTP_DTS).dtbo $(CTP_DTS).dts
	sudo cp $(CTP_DTS).dtbo /boot/firmware/overlays/

	@echo "--> Configuring module autoload..."
	sudo touch $(MODCONF)
	for mod in panel_sitronix_st7701 regmap_i2c edt_ft5x06; do \
		grep -qxF "$$mod" $(MODCONF) || echo "$$mod" | sudo tee -a $(MODCONF) > /dev/null; \
	done

	@echo "--> Configuring config.txt..."
	grep -qxF "dtoverlay=$(PANEL_DTS)" $(CONFIG) || echo "dtoverlay=$(PANEL_DTS)" | sudo tee -a $(CONFIG) > /dev/null
	grep -qxF "dtoverlay=$(CTP_DTS)" $(CONFIG) || echo "dtoverlay=$(CTP_DTS)" | sudo tee -a $(CONFIG) > /dev/null
	@# i2c_vc enables the Pi 3/4 I2C0 mux; it does not exist on the Pi 5
	@if ! grep -aq "Raspberry Pi 5" /proc/device-tree/model; then \
		grep -qxF "dtparam=i2c_vc=on" $(CONFIG) || echo "dtparam=i2c_vc=on" | sudo tee -a $(CONFIG) > /dev/null; \
	fi
	@grep -q '^dtoverlay=vc4-kms-v3d' $(CONFIG) || echo "WARNING: dtoverlay=vc4-kms-v3d not found in $(CONFIG)"

	@echo ""
	@echo "=== Install complete. Reboot to apply. ==="

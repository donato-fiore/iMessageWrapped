ARCHS = arm64
ifeq ($(SIM),1)
	TARGET = simulator:clang:17.2:14.0
	ARCHS += x86_64
	THEOS_PACKAGE_SCHEME =
	THEOS_PACKAGE_INSTALL_PREFIX = /opt/simject
else
	TARGET = iphone:clang:16.5:14.0
	ARCHS += arm64e
	THEOS_PACKAGE_SCHEME = rootless
endif

INSTALL_TARGET_PROCESSES = MobileSMS


include $(THEOS)/makefiles/common.mk

TWEAK_NAME = iMessageWrapped

iMessageWrapped_FILES := Tweak.x $(shell find . -type d \( -name .theos -o -path ./test -o -path ./tests \) -prune -o -type f -name '*.m' -print)
iMessageWrapped_CFLAGS = -fobjc-arc -fvisibility=hidden
iMessageWrapped_FRAMEWORKS = Contacts UIKit
iMessageWrapped_PRIVATE_FRAMEWORKS = EmojiFoundation
iMessageWrapped_LIBRARIES = sqlite3
iMessageWrapped_BUNDLE_NAME = iMessageWrapped
iMessageWrapped_BUNDLE_RESOURCE_DIRS = Resources

ifneq ($(filter 1 true yes,$(DEMO)),)
iMessageWrapped_CFLAGS += -DIMW_DEMO=1
endif

include $(THEOS_MAKE_PATH)/tweak.mk

deploy:: package
ifeq ($(SIM),1)
	@echo "Deploying to simulator..."
	sudo cp $(THEOS_STAGING_DIR)/$(THEOS_PACKAGE_INSTALL_PREFIX)/Library/MobileSubstrate/DynamicLibraries/$(TWEAK_NAME).dylib $(THEOS_PACKAGE_INSTALL_PREFIX)/Library/MobileSubstrate/DynamicLibraries/$(TWEAK_NAME).dylib
	sudo cp $(THEOS_STAGING_DIR)/$(THEOS_PACKAGE_INSTALL_PREFIX)/Library/MobileSubstrate/DynamicLibraries/$(TWEAK_NAME).plist $(THEOS_PACKAGE_INSTALL_PREFIX)/Library/MobileSubstrate/DynamicLibraries/$(TWEAK_NAME).plist
	sudo mkdir -p "$(THEOS_PACKAGE_INSTALL_PREFIX)/Library/Application Support/$(TWEAK_NAME)"
	sudo rm -rf "$(THEOS_PACKAGE_INSTALL_PREFIX)/Library/Application Support/$(TWEAK_NAME)/$(TWEAK_NAME).bundle"
	sudo cp -R "$(THEOS_STAGING_DIR)/$(THEOS_PACKAGE_INSTALL_PREFIX)/Library/Application Support/$(TWEAK_NAME)/$(TWEAK_NAME).bundle" "$(THEOS_PACKAGE_INSTALL_PREFIX)/Library/Application Support/$(TWEAK_NAME)/$(TWEAK_NAME).bundle"

	@echo "Restarting SpringBoard..."
	resim
else
	@echo "Deploying to physical device..."
	@$(MAKE) install
endif

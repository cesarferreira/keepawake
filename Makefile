APP_NAME    := KeepAwake
BUNDLE_ID   := com.cesarferreira.keepawake
VERSION     := 0.1.0
BINARY      := keepawake

APP_DIR     := $(APP_NAME).app
INSTALL_DIR := /Applications
TARGET_DIR   = $(shell cargo metadata --format-version 1 --no-deps 2>/dev/null | python3 -c 'import sys,json;print(json.load(sys.stdin)["target_directory"])')
RELEASE_URL := https://github.com/cesarferreira/keepawake/releases/latest/download

.PHONY: build bundle install install-release uninstall clean run

## Build the release binary
build:
	cargo build --release

define bundle-app
	mkdir -p "$(1)/Contents/MacOS" "$(1)/Contents/Resources"; \
	cp "$(2)" "$(1)/Contents/MacOS/$(BINARY)"; \
	cp assets/AppIcon.icns "$(1)/Contents/Resources/AppIcon.icns"; \
	sed -e 's/$${BUNDLE_ID}/$(BUNDLE_ID)/' \
	    -e 's/$${APP_NAME}/$(APP_NAME)/' \
	    -e "s/\$${VERSION}/$(3)/" \
	    Info.plist > "$(1)/Contents/Info.plist"
endef

define install-app
	rm -rf "$(INSTALL_DIR)/$(APP_DIR)"; \
	cp -r "$(1)" "$(INSTALL_DIR)/$(APP_DIR)"; \
	touch "$(INSTALL_DIR)/$(APP_DIR)"; \
	killall Finder 2>/dev/null || true; \
	echo "Installed to $(INSTALL_DIR)/$(APP_DIR)"
endef

## Build + package into KeepAwake.app
bundle: build
	@set -e; $(call bundle-app,$(APP_DIR),$(TARGET_DIR)/release/$(BINARY),$(VERSION))
	@echo "Built $(APP_DIR)"

## Install to /Applications (may need sudo)
install: bundle
	@set -e; $(call install-app,$(APP_DIR))

## Download the latest GitHub release and install it to /Applications
install-release:
	@set -eu; \
	case "$$(uname -s):$$(uname -m)" in \
		Darwin:arm64) arch=aarch64 ;; \
		Darwin:x86_64) arch=x86_64 ;; \
		*) echo "install-release requires an Apple silicon or Intel Mac" >&2; exit 1 ;; \
	esac; \
	work_dir=$$(mktemp -d); \
	trap 'rm -rf "$$work_dir"' EXIT; \
	binary="$$work_dir/$(BINARY)"; \
	curl --fail --silent --show-error --location --output "$$binary" \
		"$(RELEASE_URL)/$(BINARY)-macos-$$arch"; \
	chmod +x "$$binary"; \
	version=$$("$$binary" --version); \
	$(call bundle-app,$$work_dir/$(APP_DIR),$$binary,$${version#$(BINARY) }); \
	$(call install-app,$$work_dir/$(APP_DIR))

## Remove from /Applications
uninstall:
	@rm -rf $(INSTALL_DIR)/$(APP_DIR)
	@echo "Removed $(INSTALL_DIR)/$(APP_DIR)"

## Clean build artifacts and app bundle
clean:
	cargo clean
	@rm -rf $(APP_DIR)

## Build, bundle, and launch
run: bundle
	@open $(APP_DIR)

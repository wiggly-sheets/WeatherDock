# WeatherDock — build interface.
#
# 'make' prints the list of targets. Every target is phony.

APP_NAME     = WeatherDock
APP_BUNDLE   = WeatherDock.app
BUILD_DIR    = build/release
PRODUCTS_DIR = $(BUILD_DIR)/Build/Products/Release
APP_PATH     = $(PRODUCTS_DIR)/$(APP_BUNDLE)
APP_ARM_PATH   = $(PRODUCTS_DIR)/WeatherDock-arm64.app
APP_INTEL_PATH = $(PRODUCTS_DIR)/WeatherDock-x86_64.app
INSTALL_DIR ?= $(HOME)/Applications
INSTALL_PATH = $(INSTALL_DIR)/$(APP_BUNDLE)
VERSION      := $(shell cat VERSION 2>/dev/null || echo 0.0.0)
RELEASE_DIR  = release
DMG_ARM      = $(RELEASE_DIR)/WeatherDock-$(VERSION)-arm64.dmg
DMG_INTEL    = $(RELEASE_DIR)/WeatherDock-$(VERSION)-x86_64.dmg
CHECKSUMS    = $(RELEASE_DIR)/checksums.txt
DMG_STAGE       = dmgstage
DMG_STAGE_ARM   = dmgstage-arm64
DMG_STAGE_INTEL = dmgstage-x86_64

HOST_ARCH := $(shell uname -m)
ifeq ($(HOST_ARCH),arm64)
HOST_APP_TARGET = app-arm
HOST_APP_PATH   = $(APP_ARM_PATH)
else
HOST_APP_TARGET = app-intel
HOST_APP_PATH   = $(APP_INTEL_PATH)
endif

# $(1) architecture, $(2) bundle path. SPM builds the binary; the bundle is
# assembled by hand: static Info.plist, actool for the asset catalog and app
# icon, the bundled font, ad-hoc codesign with the app entitlements.
define assemble_app
	@rm -rf "$(2)"
	@mkdir -p "$(2)/Contents/MacOS" "$(2)/Contents/Resources"
	@swift build -c release --arch $(1)
	@bin=$$(swift build -c release --arch $(1) --show-bin-path) && \
		cp "$$bin/$(APP_NAME)" "$(2)/Contents/MacOS/$(APP_NAME)"
	@cp WeatherDock/Info.plist "$(2)/Contents/Info.plist"
	@/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $(VERSION)" "$(2)/Contents/Info.plist"
	@printf 'APPL????' > "$(2)/Contents/PkgInfo"
	@cp WeatherDock/Fonts/SymbolsNerdFont-Regular.ttf "$(2)/Contents/Resources/"
	@xcrun actool WeatherDock/Assets.xcassets WeatherDock/AppIcon.icon \
		--compile "$(2)/Contents/Resources" \
		--output-partial-info-plist "$(2)/Contents/Resources/actool-partial.plist" \
		--platform macosx --minimum-deployment-target 26.0 --target-device mac \
		--app-icon AppIcon --include-all-app-icons > /dev/null
	@rm -f "$(2)/Contents/Resources/actool-partial.plist"
	@codesign --force --sign - --options runtime \
		--entitlements WeatherDock/WeatherDock.entitlements "$(2)"
	@echo "Built $(2)"
endef

# $(1) staging directory, $(2) output image, $(3) application bundle
define create_dmg
	@command -v create-dmg >/dev/null || { echo "error: create-dmg is required; run brew install create-dmg."; exit 1; }
	@rm -rf "$(1)" "$(2)"
	@mkdir -p "$(1)" "$(dir $(2))"
	@cp -R "$(3)" "$(1)/$(APP_BUNDLE)"
	create-dmg --no-internet-enable --volname "WeatherDock" \
		--window-pos 200 120 --window-size 660 400 --icon-size 100 \
		--icon "$(APP_BUNDLE)" 180 200 --app-drop-link 480 200 \
		"$(2)" "$(1)/$(APP_BUNDLE)"
	@rm -rf "$(1)"
	@echo "Created $(2)"
endef

# The version of a release comes from the command line:
#   make release VERSION=1.2.3
ifeq ($(origin VERSION),command line)
RELEASE_VERSION := $(strip $(VERSION))
else
RELEASE_VERSION := $(strip $(RELEASE))
endif

.PHONY: help build test verify app app-arm app-intel \
	dmg dmg-arm dmg-intel \
	release-artifacts release-notes release install run clean

.DEFAULT_GOAL := help

help:
	@printf '%s\n' \
		'WeatherDock — build targets.' \
		'' \
		'  help                 List every target (default).' \
		'  build                Build the Debug binary (swift build).' \
		'  test                 Run the changelog check and a Debug build.' \
		'  verify               Check both built apps: version, architecture, bundled font, signature.' \
		'  app                  Build the arm64 and x86_64 Release app bundles.' \
		'  app-arm              Build the Apple silicon (arm64) bundle.' \
		'  app-intel            Build the Intel (x86_64) bundle.' \
		'  dmg                  Build the arm64 and x86_64 disk images.' \
		'  dmg-arm              Build release/WeatherDock-<version>-arm64.dmg.' \
		'  dmg-intel            Build release/WeatherDock-<version>-x86_64.dmg.' \
		'  release-artifacts    Build both disk images and release/checksums.txt, then verify the checksums.' \
		'  release-notes VERSION=x.y.z  Print the changelog section of a version.' \
		'  release VERSION=x.y.z  Bump the changelog and VERSION, test, build, verify, commit and tag.' \
		'  install              Build and copy the host architecture app into ~/Applications.' \
		'  run                  Install and launch the app from ~/Applications.' \
		'  clean                Remove the build output and the release directory.' \
		'' \
		'Notes' \
		'  WeatherDock ships two bundles: WeatherDock-arm64.app and WeatherDock-x86_64.app.' \
		'  Build is Swift Package Manager only: swift build plus hand bundle assembly (actool, codesign).' \
		'  Signing stays ad-hoc: codesign --force --sign -.' \
		'  CHANGELOG.md follows the shared shape and make test checks it.' \
		'  make release VERSION=1.2.3 moves [Unreleased] to the version, writes' \
		'  VERSION, runs the tests, builds and verifies the disk images, commits the' \
		'  bump, tags v1.2.3 locally and prints the push commands. It never pushes.' \
		'  create-dmg is required for the dmg targets: brew install create-dmg.'

build:
	swift build

test:
	./scripts/changelog.sh check
	$(MAKE) build

app: app-arm app-intel

app-arm:
	$(call assemble_app,arm64,$(APP_ARM_PATH))

app-intel:
	$(call assemble_app,x86_64,$(APP_INTEL_PATH))

verify:
	@for pair in "arm64:$(APP_ARM_PATH)" "x86_64:$(APP_INTEL_PATH)"; do \
		arch="$${pair%%:*}"; path="$${pair#*:}"; \
		test -d "$$path" || { echo "error: no app at $$path; run make app first."; exit 1; }; \
		version="$$( /usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$$path/Contents/Info.plist")"; \
		test "$$version" = "$(VERSION)" || { echo "error: $$path reports $$version, but $(VERSION) was expected."; exit 1; }; \
		check_arch() { \
			got="$$(lipo -archs "$$1" | tr ' ' '\n' | sort | tr '\n' ' ' | xargs)"; \
			test "$$got" = "$$2" || { echo "error: $$1 holds [$$got], expected [$$2]."; exit 1; }; \
		}; \
		check_arch "$$path/Contents/MacOS/WeatherDock" "$$arch"; \
		test -f "$$path/Contents/Resources/SymbolsNerdFont-Regular.ttf" || { echo "error: the bundled Nerd Font is missing from $$path."; exit 1; }; \
		codesign --verify --deep --strict "$$path"; \
		codesign -dv "$$path" 2>&1 | grep -q 'Signature=adhoc' || { echo "error: $$path is not ad-hoc signed."; exit 1; }; \
		echo "Verified $$path ($$arch)."; \
	done

dmg: dmg-arm dmg-intel

dmg-arm: app-arm
	$(call create_dmg,$(DMG_STAGE_ARM),$(DMG_ARM),$(APP_ARM_PATH))

dmg-intel: app-intel
	$(call create_dmg,$(DMG_STAGE_INTEL),$(DMG_INTEL),$(APP_INTEL_PATH))

release-artifacts: dmg
	@cd $(RELEASE_DIR) && shasum -a 256 "$$(basename $(DMG_ARM))" "$$(basename $(DMG_INTEL))" > "$$(basename $(CHECKSUMS))"
	@cd $(RELEASE_DIR) && shasum -a 256 -c "$$(basename $(CHECKSUMS))"
	@cat "$(CHECKSUMS)"

release-notes:
	@if [ -z "$(RELEASE_VERSION)" ]; then \
		echo "error: make release-notes needs a version, for example: make release-notes VERSION=1.2.3"; \
		exit 1; \
	fi
	@./scripts/changelog.sh notes "$(RELEASE_VERSION)"

release:
	@if [ -z "$(RELEASE_VERSION)" ]; then \
		echo "error: make release needs a version, for example: make release VERSION=1.2.3"; \
		exit 1; \
	fi
	@APP_NAME="$(APP_NAME)" REMOTE=origin ./scripts/release.sh "$(RELEASE_VERSION)"

install: $(HOST_APP_TARGET)
	@mkdir -p "$(INSTALL_DIR)"
	@rm -rf "$(INSTALL_PATH)"
	@ditto "$(HOST_APP_PATH)" "$(INSTALL_PATH)"
	@echo "Installed $(HOST_ARCH) build to $(INSTALL_PATH)"

run: install
	@open "$(INSTALL_PATH)"

clean:
	rm -rf .build build $(RELEASE_DIR) $(DMG_STAGE) $(DMG_STAGE_ARM) $(DMG_STAGE_INTEL) \
	WeatherDock-*.dmg WeatherDock-*.dmg.sha256

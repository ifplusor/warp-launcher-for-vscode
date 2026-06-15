# SPDX-FileCopyrightText: 2026 James Yean
# SPDX-License-Identifier: BSD-3-Clause

.PHONY: build install clean

BUILD_DIR   := $(CURDIR)/build
APP_NAME    := Ghostty.app
APP_BUNDLE  := $(BUILD_DIR)/$(APP_NAME)
INSTALL_DIR := $(HOME)/Applications
BINARY      := $(BUILD_DIR)/WarpLauncher

SWIFT_SRC   := Sources/WarpLauncher.swift
PLIST       := Resources/Info.plist
PACKAGE     := scripts/package.sh

SWIFTFLAGS  := -O

# Force recompilation when flags change, by encoding the flags into a
# target-specific marker file that the binary depends on.
# Uses = (not :=) so $(SWIFTFLAGS) sees command-line overrides.
SWIFTFLAGS_FILE = $(BUILD_DIR)/.flags_$(shell echo "$(SWIFTFLAGS)" | md5 -q)

# ---------------------------------------------------------------------------
# Compile
# ---------------------------------------------------------------------------
$(SWIFTFLAGS_FILE):
	@mkdir -p $(BUILD_DIR)
	@rm -f $(BUILD_DIR)/.flags_*
	@touch $@

$(BINARY): $(SWIFT_SRC) $(SWIFTFLAGS_FILE)
	@echo "==> Compiling $(SWIFT_SRC)"
	swiftc $(SWIFTFLAGS) -o $@ $<

# ---------------------------------------------------------------------------
# Assemble .app bundle from the compiled binary
# ---------------------------------------------------------------------------
$(APP_BUNDLE): $(BINARY) $(PLIST) $(PACKAGE)
	@bash $(PACKAGE) --binary $(BINARY) --plist $(PLIST) --out $(APP_BUNDLE)

build: $(APP_BUNDLE)

# ---------------------------------------------------------------------------
# Install into ~/Applications and register with Launch Services
# ---------------------------------------------------------------------------
install: build
	@echo "==> Installing to $(INSTALL_DIR)/$(APP_NAME)..."
	rm -rf "$(INSTALL_DIR)/$(APP_NAME)"
	cp -r "$(APP_BUNDLE)" "$(INSTALL_DIR)/"
	/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$(INSTALL_DIR)/$(APP_NAME)"
	@echo "==> Installed."

# ---------------------------------------------------------------------------
clean:
	rm -rf $(BUILD_DIR)


.PHONY: help build build-roothide build-rootless build-rootful build-release \
	build-release-roothide build-release-rootless build-release-rootful \
	build-sh build-sh-roothide build-sh-rootless build-sh-rootful \
	package install clean check gh-build-roothide gh-build-rootless gh-build-rootful \
	dev-build dev-install dev-test kfd-probe kfd-build kfd-info

# ─────────────────────────────────────────────────────────────
# KERNEL BACKEND (ép qua Dopamine/libkfd)
# ─────────────────────────────────────────────────────────────
# dopamine → libjailbreak (Dopamine 3.0+, iOS 16.6–17.3.1)
# libkfd   → libkfd (iOS 14–16.5.1)
# none     → chỉ đọc IORegistry, không ép
KFD_BACKEND ?= dopamine

LIBKFD_PATH       ?= $(PWD)/KernelPatches/libkfd
LIBJAILBREAK_PATH ?= $(PWD)/KernelPatches/libjailbreak
ENTITLEMENTS      ?= $(PWD)/Preferences/entitlements.plist

ifeq ($(KFD_BACKEND),dopamine)
    KFD_CFLAGS  := -DUSE_LIBJAILBREAK=1 -I$(LIBJAILBREAK_PATH)/include
    KFD_LDFLAGS := -L$(LIBJAILBREAK_PATH)/build -ljailbreak
    KFD_LIBS    := $(LIBJAILBREAK_PATH)/build/libjailbreak.a
else ifeq ($(KFD_BACKEND),libkfd)
    KFD_CFLAGS  := -DUSE_LIBKFD=1 -I$(LIBKFD_PATH)/include
    KFD_LDFLAGS := -L$(LIBKFD_PATH)/build -lkfd
    KFD_LIBS    := $(LIBKFD_PATH)/build/libkfd.a
else
    KFD_CFLAGS  := -DNO_KFD=1
    KFD_LDFLAGS :=
    KFD_LIBS    :=
endif

# Default target
help:
	@echo "CLTM Disabler - Build targets:"
	@echo ""
	@echo "Kernel backend: $(KFD_BACKEND)  (đổi: make <target> KFD_BACKEND=dopamine|libkfd|none)"
	@echo "Entitlements:   $(ENTITLEMENTS)"
	@echo ""
	@echo "Development (Luros):"
	@echo "  make build              Build for current device (roothide/rootless)"
	@echo "  make build-roothide     Build for roothide bootstrap (Luros)"
	@echo "  make build-rootless     Build for rootless bootstrap (Luros)"
	@echo "  make build-rootful      Build for rootful bootstrap (Luros)"
	@echo "  make build-release      Build release (roothide + rootless + rootful)"
	@echo "  make build-release-roothide  Release build for roothide"
	@echo "  make build-release-rootless  Release build for rootless"
	@echo "  make build-release-rootful   Release build for rootful"
	@echo ""
	@echo "Kernel Exploit:"
	@echo "  make kfd-probe          Probe máy có hỗ trợ kfd không"
	@echo "  make kfd-build          Build libkfd/libjailbreak backend"
	@echo "  make kfd-info           In thông tin backend hiện tại"
	@echo ""
	@echo "GitHub/CI (bash script):"
	@echo "  make build-sh           Build using luros/build.sh script"
	@echo "  make build-sh-roothide  Build roothide with script"
	@echo "  make build-sh-rootless  Build rootless with script"
	@echo "  make build-sh-rootful   Build rootful with script"
	@echo ""
	@echo "Install & Test:"
	@echo "  make install            Build (Luros) and install package"
	@echo "  make dev-build          Syntax check + build"
	@echo "  make dev-install        Build, install, and test"
	@echo "  make dev-test           Run logs for ThermalMonitor"
	@echo ""
	@echo "Maintenance:"
	@echo "  make clean              Remove build artifacts"
	@echo "  make check              Syntax check compilation"
	@echo "  make help               Show this help message"

# ============ KERNEL BACKEND ============

kfd-info:
	@echo "KFD_BACKEND  = $(KFD_BACKEND)"
	@echo "KFD_CFLAGS   = $(KFD_CFLAGS)"
	@echo "KFD_LDFLAGS  = $(KFD_LDFLAGS)"
	@echo "KFD_LIBS     = $(KFD_LIBS)"
	@echo "ENTITLEMENTS = $(ENTITLEMENTS)"
	@if [ -f "$(ENTITLEMENTS)" ]; then \
		echo "✓ entitlements file tồn tại"; \
	else \
		echo "✗ entitlements file KHÔNG tồn tại tại $(ENTITLEMENTS)"; \
	fi

kfd-build:
ifeq ($(KFD_BACKEND),dopamine)
	@echo "→ Build libjailbreak (Dopamine)..."
	@if [ ! -d "$(LIBJAILBREAK_PATH)" ]; then \
		echo "✗ Thiếu $(LIBJAILBREAK_PATH)"; \
		echo "  git clone https://github.com/opa334/Dopamine.git $(LIBJAILBREAK_PATH)"; \
		exit 1; \
	fi
	$(MAKE) -C $(LIBJAILBREAK_PATH)/basebin libjailbreak
else ifeq ($(KFD_BACKEND),libkfd)
	@echo "→ Build libkfd..."
	@if [ ! -d "$(LIBKFD_PATH)" ]; then \
		echo "✗ Thiếu $(LIBKFD_PATH)"; \
		echo "  git clone https://github.com/felix-pb/kfd.git $(LIBKFD_PATH)"; \
		exit 1; \
	fi
	$(MAKE) -C $(LIBKFD_PATH) libkfd
else
	@echo "→ KFD_BACKEND=none — bỏ qua build backend"
endif

kfd-probe:
	@echo "════════════════════════════════════════════════"
	@echo "KFD Probe — kiểm tra hỗ trợ kernel exploit"
	@echo "════════════════════════════════════════════════"
	@DEVICE_IOS=$$(luros_device_info --key ios_version 2>/dev/null || echo unknown); \
	 DEVICE_MODEL=$$(luros_device_info --key hw_machine 2>/dev/null || echo unknown); \
	 echo "iOS:        $$DEVICE_IOS"; \
	 echo "hw.machine: $$DEVICE_MODEL"; \
	 echo ""; \
	 case "$$DEVICE_IOS" in \
	   14.*|15.*) echo "✓ iOS 14–15: dùng KFD_BACKEND=libkfd" ;; \
	   16.0*|16.1*|16.2*|16.3*|16.4*|16.5.*) echo "✓ iOS 16.0–16.5: dùng KFD_BACKEND=libkfd" ;; \
	   16.6.*|17.0*|17.1*|17.2*|17.3.*) echo "✓ iOS 16.6–17.3.1: dùng KFD_BACKEND=dopamine" ;; \
	   17.4*|17.5*|17.6*|17.7*|18.*) echo "⚠ iOS 17.4+: KHÔNG có SPTM bypass — chỉ đọc DVFS" ;; \
	   *) echo "? Không xác định" ;; \
	 esac

# ============ Luros Development Commands ============

# Build for roothide using Luros
build-roothide: kfd-build
	@echo "Building CLTM Disabler for roothide (backend=$(KFD_BACKEND))..."
	luros_project_build --bootstrap roothide --configuration debug \
		--cflags "$(KFD_CFLAGS)" --ldflags "$(KFD_LDFLAGS)" \
		--entitlements "$(ENTITLEMENTS)"

# Build for rootless using Luros
build-rootless: kfd-build
	@echo "Building CLTM Disabler for rootless (backend=$(KFD_BACKEND))..."
	luros_project_build --bootstrap rootless --configuration debug \
		--cflags "$(KFD_CFLAGS)" --ldflags "$(KFD_LDFLAGS)" \
		--entitlements "$(ENTITLEMENTS)"

# Build for rootful using Luros
build-rootful: kfd-build
	@echo "Building CLTM Disabler for rootful (backend=$(KFD_BACKEND))..."
	luros_project_build --bootstrap rootful --configuration debug \
		--cflags "$(KFD_CFLAGS)" --ldflags "$(KFD_LDFLAGS)" \
		--entitlements "$(ENTITLEMENTS)"

# Build for release (roothide)
build-release-roothide: kfd-build
	@echo "Building CLTM Disabler release for roothide (backend=$(KFD_BACKEND))..."
	luros_project_build --bootstrap roothide --configuration release \
		--cflags "$(KFD_CFLAGS)" --ldflags "$(KFD_LDFLAGS)" \
		--entitlements "$(ENTITLEMENTS)"

# Build for release (rootless)
build-release-rootless: kfd-build
	@echo "Building CLTM Disabler release for rootless (backend=$(KFD_BACKEND))..."
	luros_project_build --bootstrap rootless --configuration release \
		--cflags "$(KFD_CFLAGS)" --ldflags "$(KFD_LDFLAGS)" \
		--entitlements "$(ENTITLEMENTS)"

# Build for release (rootful)
build-release-rootful: kfd-build
	@echo "Building CLTM Disabler release for rootful (backend=$(KFD_BACKEND))..."
	luros_project_build --bootstrap rootful --configuration release \
		--cflags "$(KFD_CFLAGS)" --ldflags "$(KFD_LDFLAGS)" \
		--entitlements "$(ENTITLEMENTS)"

# Build both release versions
build-release: build-release-roothide build-release-rootless build-release-rootful
	@echo "Release builds complete (roothide + rootless + rootful)"

# Default build (roothide)
build: build-roothide

# ============ Script-based Commands (GitHub Actions) ============

# Build using build.sh script - requires Luros environment variables
build-sh:
	@echo "Building with luros/build.sh script..."
	@if [ -z "$$LUROS_PACKAGE_DIR" ] || [ -z "$$LUROS_PROJECT_ROOT" ]; then \
		echo "Error: Luros environment not set. Use: luros_project_build"; \
		exit 1; \
	fi
	LUROS_KFD_BACKEND=$(KFD_BACKEND) \
	LUROS_CFLAGS="$(KFD_CFLAGS)" \
	LUROS_LDFLAGS="$(KFD_LDFLAGS)" \
	LUROS_ENTITLEMENTS="$(ENTITLEMENTS)" \
	bash luros/build.sh

build-sh-roothide:
	@echo "Building roothide with script..."
	@export LUROS_BOOTSTRAP=roothide LUROS_ARCHITECTURE=iphoneos-arm64e \
	         LUROS_KFD_BACKEND=$(KFD_BACKEND) \
	         LUROS_CFLAGS="$(KFD_CFLAGS)" \
	         LUROS_LDFLAGS="$(KFD_LDFLAGS)" \
	         LUROS_ENTITLEMENTS="$(ENTITLEMENTS)"; \
	bash luros/build.sh

build-sh-rootless:
	@echo "Building rootless with script..."
	@export LUROS_BOOTSTRAP=rootless LUROS_ARCHITECTURE=iphoneos-arm64 \
	         LUROS_KFD_BACKEND=$(KFD_BACKEND) \
	         LUROS_CFLAGS="$(KFD_CFLAGS)" \
	         LUROS_LDFLAGS="$(KFD_LDFLAGS)" \
	         LUROS_ENTITLEMENTS="$(ENTITLEMENTS)"; \
	bash luros/build.sh

build-sh-rootful:
	@echo "Building rootful with script..."
	@export LUROS_BOOTSTRAP=rootful LUROS_ARCHITECTURE=iphoneos-arm \
	         LUROS_KFD_BACKEND=$(KFD_BACKEND) \
	         LUROS_CFLAGS="$(KFD_CFLAGS)" \
	         LUROS_LDFLAGS="$(KFD_LDFLAGS)" \
	         LUROS_ENTITLEMENTS="$(ENTITLEMENTS)"; \
	bash luros/build.sh

# ============ Package & Install ============

# Package the built tweak
package: build
	@echo "Package built successfully"

# Install the package
install: build
	@echo "Installing CLTM Disabler..."
	luros_package_install
	luros_device_respring
	luros_package_confirm_loaded --respring

# ============ Maintenance ============

# Clean build artifacts
clean:
	@echo "Cleaning build artifacts..."
	rm -rf build/
	rm -rf stage/
	rm -rf artifacts/
	rm -f build-*.dylib pref-*
	find . -name "*.dylib" -type f -delete
	find . -name "*.o" -type f -delete

# Check compilation without linking
check:
	@echo "Checking Tweak.m syntax (backend=$(KFD_BACKEND))..."
	clang -fsyntax-only \
		-fPIC \
		-fvisibility=hidden \
		-miphoneos-version-min=12.0 \
		-I. -IKernelPatches \
		$(KFD_CFLAGS) \
		-framework Foundation \
		-framework IOKit \
		-framework CoreFoundation \
		Tweak.m
	@echo "✓ Syntax check passed"

# ============ Development Workflow ============

dev-build: check build
	@echo "Development build complete"

dev-install: install
	@echo "Development install and test complete"

dev-test: install
	@echo "Reading ThermalMonitor logs..."
	luros_log_read --process ThermalMonitor --listen_seconds 10

# ============ CI/CD Targets ============

# GitHub Actions equivalent
ci-build-roothide:
	@echo "CI build roothide..."
	luros_project_build --bootstrap roothide --configuration release \
		--cflags "$(KFD_CFLAGS)" --ldflags "$(KFD_LDFLAGS)" \
		--entitlements "$(ENTITLEMENTS)"

ci-build-rootless:
	@echo "CI build rootless..."
	luros_project_build --bootstrap rootless --configuration release \
		--cflags "$(KFD_CFLAGS)" --ldflags "$(KFD_LDFLAGS)" \
		--entitlements "$(ENTITLEMENTS)"

ci-build-rootful:
	@echo "CI build rootful..."
	luros_project_build --bootstrap rootful --configuration release \
		--cflags "$(KFD_CFLAGS)" --ldflags "$(KFD_LDFLAGS)" \
		--entitlements "$(ENTITLEMENTS)"

ci-build: ci-build-roothide ci-build-rootless ci-build-rootful
	@echo "CI builds complete"

# GitHub Actions (giữ tên cũ user dùng)
gh-build-roothide: ci-build-roothide
gh-build-rootless: ci-build-rootless
gh-build-rootful: ci-build-rootful

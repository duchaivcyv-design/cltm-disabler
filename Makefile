.PHONY: help build build-roothide build-rootless build-release build-release-roothide build-release-rootless \
	build-sh build-sh-roothide build-sh-rootless package install clean check gh-build-roothide gh-build-rootless \
	dev-build dev-install dev-test

# Default target
help:
	@echo "CLTM Disabler - Build targets:"
	@echo ""
	@echo "Development (Luros):"
	@echo "  make build              Build for current device (roothide/rootless)"
	@echo "  make build-roothide     Build for roothide bootstrap (Luros)"
	@echo "  make build-rootless     Build for rootless bootstrap (Luros)"
	@echo "  make build-release      Build release (roothide + rootless)"
	@echo "  make build-release-roothide  Release build for roothide"
	@echo "  make build-release-rootless  Release build for rootless"
	@echo ""
	@echo "GitHub/CI (bash script):"
	@echo "  make build-sh           Build using luros/build.sh script"
	@echo "  make build-sh-roothide  Build roothide with script"
	@echo "  make build-sh-rootless  Build rootless with script"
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

# ============ Luros Development Commands ============

# Build for roothide using Luros
build-roothide:
	@echo "Building CLTM Disabler for roothide..."
	luros_project_build --bootstrap roothide --configuration debug

# Build for rootless using Luros
build-rootless:
	@echo "Building CLTM Disabler for rootless..."
	luros_project_build --bootstrap rootless --configuration debug

# Build for release (roothide)
build-release-roothide:
	@echo "Building CLTM Disabler release for roothide..."
	luros_project_build --bootstrap roothide --configuration release

# Build for release (rootless)
build-release-rootless:
	@echo "Building CLTM Disabler release for rootless..."
	luros_project_build --bootstrap rootless --configuration release

# Build both release versions
build-release: build-release-roothide build-release-rootless
	@echo "Release builds complete"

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
	bash luros/build.sh

build-sh-roothide:
	@echo "Building roothide with script..."
	@export LUROS_BOOTSTRAP=roothide LUROS_ARCHITECTURE=iphoneos-arm64e; \
	bash luros/build.sh

build-sh-rootless:
	@echo "Building rootless with script..."
	@export LUROS_BOOTSTRAP=rootless LUROS_ARCHITECTURE=iphoneos-arm64; \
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
	rm -f build-*.dylib
	find . -name "*.dylib" -type f -delete
	find . -name "*.o" -type f -delete

# Check compilation without linking
check:
	@echo "Checking Tweak.m syntax..."
	clang -fsyntax-only \
		-fPIC \
		-fvisibility=hidden \
		-miphoneos-version-min=15.0 \
		-I. -IKernelPatches \
		-framework Foundation \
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
	luros_project_build --bootstrap roothide --configuration release

ci-build-rootless:
	@echo "CI build rootless..."
	luros_project_build --bootstrap rootless --configuration release

ci-build: ci-build-roothide ci-build-rootless
	@echo "CI builds complete"


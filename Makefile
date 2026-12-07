APP_NAME   := TimeTaggerToggl
CONFIG     ?= debug
APP_BUNDLE := build/$(CONFIG)/$(APP_NAME).app
SOURCES    := Package.swift Sources Tests
# With only the Command Line Tools installed, SwiftPM does not find the
# Swift Testing macro plugin on its own, so point the compiler to it.
TEST_FLAGS := -Xswiftc -plugin-path -Xswiftc $(shell dirname $(shell xcrun -f swiftc))/../lib/swift/host/plugins/testing

.DEFAULT_GOAL := help
.PHONY: help build test app run format lint style clean

help: ## Show available targets
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  %-18s %s\n", $$1, $$2}'

build: ## Compile (CONFIG=debug|release)
	swift build -c $(CONFIG)

test: ## Run unit tests
	swift test $(TEST_FLAGS)

app: build ## Assemble and ad-hoc sign the .app bundle in build/
	rm -rf $(APP_BUNDLE)
	mkdir -p $(APP_BUNDLE)/Contents/MacOS
	cp Resources/Info.plist $(APP_BUNDLE)/Contents/
	cp "$$(swift build -c $(CONFIG) --show-bin-path)/$(APP_NAME)" $(APP_BUNDLE)/Contents/MacOS/
	codesign --force --sign - $(APP_BUNDLE)

run: app ## Build and (re)launch the app
	-pkill -x $(APP_NAME)
	open $(APP_BUNDLE)

format: ## Format sources in place
	swift format format --in-place --recursive $(SOURCES)

lint: ## Check formatting and style rules (fails on findings)
	swift format lint --strict --recursive $(SOURCES)

style: format lint ## Format, then lint what formatting cannot fix

clean: ## Remove build artifacts
	swift package clean
	rm -rf build

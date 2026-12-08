APP_NAME   := TimeTaggerToggle
CONFIG     ?= debug
APP_BUNDLE := build/$(CONFIG)/$(APP_NAME).app
# Release builds run on both Apple silicon and Intel Macs.
SWIFT_BUILD = swift build -c $(CONFIG) $(if $(filter release,$(CONFIG)),--arch arm64 --arch x86_64)
# The app version; the release workflow passes the one of the git tag.
VERSION    ?= $(shell plutil -extract CFBundleShortVersionString raw Resources/Info.plist)
ICON       := build/AppIcon.icns
# actool (Xcode 26+) compiles the Icon Composer icon with light and dark
# variants for macOS 26+. Without it the app gets only the plain .icns.
ACTOOL     := $(shell xcrun --find actool 2>/dev/null)
ASSETS     := $(if $(ACTOOL),build/actool/Assets.car)
SOURCES    := Package.swift Sources Tests scripts
# With only the Command Line Tools installed, SwiftPM does not find the
# Swift Testing macro plugin on its own, so point the compiler to it.
TEST_FLAGS := -Xswiftc -plugin-path -Xswiftc $(shell dirname $(shell xcrun -f swiftc))/../lib/swift/host/plugins/testing

# Local TimeTagger server for testing, without a volume (data is discarded on
# docker-down). The credentials are user "test" with the bcrypt hash of "test".
TT_NAME        := timetagger-dev
TT_IMAGE       := ghcr.io/almarklein/timetagger:latest
TT_URL         := http://localhost:8080/timetagger/
TT_CREDENTIALS := test:$$2b$$08$$m75n3HDI//oa.qqg76ccweTdSAcYYQshTUbYQ2VSz4u2iIWs0nLcm
# Log in with username/password for a web token, then exchange it for an API token.
TT_TOKEN = $$(curl -fs $(TT_URL)api/v2/bootstrap_authentication \
	-d "$$(echo '{"method":"usernamepassword","username":"test","password":"test"}' | base64)" \
	| plutil -extract token raw -o - - \
	| xargs -I{} curl -fs -H 'authtoken: {}' $(TT_URL)api/v2/apitoken \
	| plutil -extract token raw -o - -)

.DEFAULT_GOAL := help
.PHONY: help build test app run release dist format lint style clean docker-up docker-down \
	docker-token test-integration

help: ## Show available targets
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  %-18s %s\n", $$1, $$2}'

build: ## Compile (CONFIG=debug|release)
	$(SWIFT_BUILD)

test: ## Run unit tests
	swift test $(TEST_FLAGS)

test-integration: docker-up ## Run integration tests against the local server
	TIMETAGGER_URL=$(TT_URL) TIMETAGGER_TOKEN="$(TT_TOKEN)" swift test $(TEST_FLAGS) --filter IntegrationTests

app: build $(ICON) $(ASSETS) ## Assemble and ad-hoc sign the .app bundle in build/
	rm -rf $(APP_BUNDLE)
	mkdir -p $(APP_BUNDLE)/Contents/MacOS $(APP_BUNDLE)/Contents/Resources
	cp Resources/Info.plist $(APP_BUNDLE)/Contents/
	cp $(ICON) $(ASSETS) Resources/stopwatch.svg $(APP_BUNDLE)/Contents/Resources/
	plutil -replace CFBundleShortVersionString -string $(VERSION) $(APP_BUNDLE)/Contents/Info.plist
	$(if $(ASSETS),plutil -insert CFBundleIconName -string AppIcon $(APP_BUNDLE)/Contents/Info.plist)
	cp "$$($(SWIFT_BUILD) --show-bin-path)/$(APP_NAME)" $(APP_BUNDLE)/Contents/MacOS/
	codesign --force --sign - $(APP_BUNDLE)

run: app ## Build and (re)launch the app
	-pkill -x $(APP_NAME)
	open $(APP_BUNDLE)

$(ICON): scripts/make-icon.swift Resources/stopwatch.svg
	swift scripts/make-icon.swift Resources/stopwatch.svg build/AppIcon.iconset
	iconutil -c icns -o $@ build/AppIcon.iconset

build/AppIcon.icon/icon.json: Resources/icon.json Resources/stopwatch.svg scripts/make-icon.swift
	mkdir -p build/AppIcon.icon/Assets
	swift scripts/make-icon.swift Resources/stopwatch.svg build/AppIcon.icon/Assets/stopwatch.png
	cp Resources/icon.json $@

build/actool/Assets.car: build/AppIcon.icon/icon.json
	mkdir -p build/actool
	$(ACTOOL) build/AppIcon.icon --compile build/actool --app-icon AppIcon --include-all-app-icons \
		--platform macosx --target-device mac --minimum-deployment-target 26.0 \
		--enable-on-demand-resources NO --development-region en \
		--output-partial-info-plist build/actool/partial-info.plist

release: ## Build the optimized app bundle into build/release/ (needs Xcode 26+)
	@test -n "$(ACTOOL)" || { echo "error: release builds need actool from Xcode 26+ for the dark icon" >&2; exit 1; }
	$(MAKE) app CONFIG=release

dist: release ## Zip the release app for a GitHub release (VERSION=x.y.z)
	ditto -c -k --keepParent build/release/$(APP_NAME).app build/$(APP_NAME)-$(VERSION).zip

format: ## Format sources in place
	swift format format --in-place --recursive $(SOURCES)

lint: ## Check formatting and style rules (fails on findings)
	swift format lint --strict --recursive $(SOURCES)

style: format lint ## Format, then lint what formatting cannot fix

docker-up: ## Start a local TimeTagger server (login: test / test)
	@docker inspect $(TT_NAME) >/dev/null 2>&1 || docker run -d --rm --name $(TT_NAME) -p 8080:80 \
		-e TIMETAGGER_BIND=0.0.0.0:80 -e TIMETAGGER_CREDENTIALS='$(TT_CREDENTIALS)' $(TT_IMAGE) >/dev/null
	@curl -fs --retry 30 --retry-delay 1 --retry-all-errors -o /dev/null $(TT_URL)status
	@echo "TimeTagger runs at $(TT_URL)"

docker-down: ## Stop the local server and discard its data
	docker stop $(TT_NAME)

docker-token: docker-up ## Print an API token for the local server
	@echo $(TT_TOKEN)

clean: ## Remove build artifacts
	swift package clean
	rm -rf build

APP_NAME   := TimeTaggerToggl
CONFIG     ?= debug
APP_BUNDLE := build/$(CONFIG)/$(APP_NAME).app
ICON       := build/AppIcon.icns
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
.PHONY: help build test app run release format lint style clean docker-up docker-down docker-token \
	test-integration

help: ## Show available targets
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  %-18s %s\n", $$1, $$2}'

build: ## Compile (CONFIG=debug|release)
	swift build -c $(CONFIG)

test: ## Run unit tests
	swift test $(TEST_FLAGS)

test-integration: docker-up ## Run integration tests against the local server
	TIMETAGGER_URL=$(TT_URL) TIMETAGGER_TOKEN="$(TT_TOKEN)" swift test $(TEST_FLAGS) --filter IntegrationTests

app: build $(ICON) ## Assemble and ad-hoc sign the .app bundle in build/
	rm -rf $(APP_BUNDLE)
	mkdir -p $(APP_BUNDLE)/Contents/MacOS $(APP_BUNDLE)/Contents/Resources
	cp Resources/Info.plist $(APP_BUNDLE)/Contents/
	cp $(ICON) Resources/stopwatch.svg $(APP_BUNDLE)/Contents/Resources/
	cp "$$(swift build -c $(CONFIG) --show-bin-path)/$(APP_NAME)" $(APP_BUNDLE)/Contents/MacOS/
	codesign --force --sign - $(APP_BUNDLE)

run: app ## Build and (re)launch the app
	-pkill -x $(APP_NAME)
	open $(APP_BUNDLE)

$(ICON): scripts/make-icon.swift Resources/stopwatch.svg
	swift scripts/make-icon.swift Resources/stopwatch.svg build/AppIcon.iconset
	iconutil -c icns -o $@ build/AppIcon.iconset

release: ## Build the optimized app bundle into build/release/
	$(MAKE) app CONFIG=release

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

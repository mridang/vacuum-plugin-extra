.PHONY: default build test lint format format-check docs generate clean clean-coverage

export GO111MODULE=on

GOTESTSUM ?= go tool gotestsum
TEST_FORMAT ?= pkgname-and-test-fails
COVER_DIR := .out/cover
JUNIT_FILE := .out/junit.xml
LCOV_FILE := .out/lcov.info

BUILD_DIR := build
BINARY := vacuum-extra
PLATFORMS := linux/amd64 linux/arm64 darwin/amd64 darwin/arm64 windows/amd64 windows/arm64

default: test

# Cross-compile the CLI for every platform
# Creates the build directory and places the binaries inside.
build:
	mkdir -p $(BUILD_DIR)
	@for platform in $(PLATFORMS); do \
		os=$${platform%/*}; arch=$${platform#*/}; ext=""; \
		if [ "$$os" = windows ]; then ext=".exe"; fi; \
		CGO_ENABLED=0 GOOS=$$os GOARCH=$$arch go build -trimpath -ldflags "-s -w" \
			-o $(BUILD_DIR)/$(BINARY)-$$os-$$arch$$ext ./cmd/$(BINARY) || exit 1; \
	done

test: clean-coverage
	mkdir -p $(dir $(LCOV_FILE))
	$(GOTESTSUM) --junitfile $(JUNIT_FILE) --format $(TEST_FORMAT) -- -coverpkg=./... -covermode=atomic -coverprofile=$(LCOV_FILE) -count=1 ./...

lint:
	go tool golangci-lint run --verbose

format:
	dprint fmt
	go fmt ./...

format-check:
	dprint check
	test -z "$$(gofmt -s -l .)"

docs:
	go run github.com/johnstarich/go/gopages@v0.1.29 -out build/docs

generate:
	go generate ./...

clean-coverage:
	rm -rf .out

clean: clean-coverage
	rm -rf $(BUILD_DIR)
	git ls-files --others --ignored --exclude-standard --directory | sed 's:/$$::' | while IFS= read -r path; do \
		if git check-attr --all -- "$$path" | grep -q ': clean: keep$$'; then \
			echo "keep $$path"; \
		elif [ "$(DELETE)" = 1 ]; then \
			echo "remove $$path"; rm -rf -- "$$path"; \
		else \
			echo "would remove $$path"; \
		fi; \
	done

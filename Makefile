
.PHONY: test test-all lint format clean

# Python versions the library supports; keep in step with requires-python and the CI matrix.
PYTHON_VERSIONS := 3.10 3.11 3.12 3.13 3.14
RESOLUTIONS := lowest-direct highest

test:
	docker-compose -f docker-compose.test.yml up --build --abort-on-container-exit --exit-code-from app-test

# Every supported Python version, each at the oldest and newest dependency versions allowed, all in
# one container: uv installs each Python and resolves each dependency set into its own environment.
test-all:
	docker-compose -f docker-compose.test.yml run --build --rm app-test sh -c '\
		set -e; export UV_PYTHON_DOWNLOADS=automatic; \
		for py in $(PYTHON_VERSIONS); do for res in $(RESOLUTIONS); do \
			echo "=== Python $$py, $$res dependencies"; \
			export UV_PROJECT_ENVIRONMENT=/tmp/venv-$$py-$$res; \
			uv sync -q --python $$py --upgrade --resolution $$res; \
			uv run --no-sync python --version; \
			uv run --no-sync pytest -q -p no:cacheprovider; \
		done; done'

lint:
	docker-compose -f docker-compose.test.yml run --build --rm app-test sh -c "uv run ruff check . && uv run ruff format --check ."

format:
	docker-compose -f docker-compose.test.yml run --build --rm app-test uv run ruff format .

clean:
	docker-compose -f docker-compose.test.yml down -v

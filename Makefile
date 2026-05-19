.PHONY: build up enter down probe

# Build the adapter image for the selected env.
build:
	ENV="$(ENV)" ./scripts/build.sh

# Start the dev container, then enter its shell.
up:
	ENV="$(ENV)" ./scripts/up.sh

# Enter an already-running dev container.
enter:
	ENV="$(ENV)" ./scripts/enter.sh

# Stop and remove the dev container.
down:
	ENV="$(ENV)" ./scripts/down.sh

# Print environment diagnostics from inside the container.
probe:
	ENV="$(ENV)" ./scripts/probe.sh

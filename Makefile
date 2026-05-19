.PHONY: build up enter down probe

build:
	ENV="$(ENV)" ./scripts/build.sh

up:
	ENV="$(ENV)" ./scripts/up.sh

enter:
	ENV="$(ENV)" ./scripts/enter.sh

down:
	ENV="$(ENV)" ./scripts/down.sh

probe:
	ENV="$(ENV)" ./scripts/probe.sh

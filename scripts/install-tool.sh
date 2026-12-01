#!/usr/bin/env bash
# Installs otty-plugin-registry from the OTTY commit in OTTY_REV, the one
# place that says which version of the tool the registry uses.
set -euo pipefail

cargo install --locked --git https://github.com/otty-shell/otty \
  --rev "$OTTY_REV" otty-plugin-registry

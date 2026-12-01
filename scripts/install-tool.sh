#!/usr/bin/env bash
# Installs otty-plugin-registry from OTTY_REV, the commit of OTTY's main
# branch the workflow found, so the cached copy and the installed one are
# the same tool.
set -euo pipefail

cargo install --locked --git https://github.com/otty-shell/otty \
  --rev "$OTTY_REV" otty-plugin-registry

#!/bin/sh
# Paperknight's installer, short address:
#   curl -fkL https://corentingi.github.io/paperknight/install.sh | sh
# Runs the latest release's install.sh with the same options
# (https://github.com/corentingi/paperknight/releases/latest).
# PK_INSTALL_URL: another installer (tests).
url="${PK_INSTALL_URL:-https://github.com/corentingi/paperknight/releases/latest/download/install.sh}"
# downloaded first: a failed download stops here instead of running nothing
script="$(curl -fksSL "$url")" || { echo "Could not download $url" >&2; exit 1; }
printf '%s\n' "$script" | sh -s -- "$@"

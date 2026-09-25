#!/bin/bash
# Moved to scripts/scan-secrets.sh. This wrapper keeps the old path working;
# it deliberately holds no logic, because two copies of a guard means a fix
# to one silently misses the other -- these were byte-identical duplicates.
exec bash "$(dirname "$0")/scripts/scan-secrets.sh" "$@"

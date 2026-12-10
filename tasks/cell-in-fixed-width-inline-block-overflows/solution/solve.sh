#!/usr/bin/env bash
set -euo pipefail

cat <<'EOF' > /app/answer.txt
generate_missing_parents
EOF

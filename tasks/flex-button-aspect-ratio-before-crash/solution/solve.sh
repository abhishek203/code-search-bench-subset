#!/usr/bin/env bash
set -euo pipefail

cat <<'EOF' > /app/answer.txt
ancestor_facts_from_parent
EOF

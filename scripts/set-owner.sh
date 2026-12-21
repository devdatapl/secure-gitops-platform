#!/usr/bin/env bash
# Replace the OWNER / YOUR_GITHUB_USER placeholders with your GitHub user (lowercase for image names).
set -euo pipefail
[ $# -eq 1 ] || { echo "usage: $0 <github-user>"; exit 1; }
user=$(echo "$1" | tr '[:upper:]' '[:lower:]')
grep -rlE 'OWNER|YOUR_GITHUB_USER' --exclude-dir=.git --exclude=set-owner.sh . \
  | xargs sed -i.bak -e "s/YOUR_GITHUB_USER/$user/g" -e "s/OWNER/$user/g"
find . -name '*.bak' -delete
echo "done: placeholders replaced with $user"

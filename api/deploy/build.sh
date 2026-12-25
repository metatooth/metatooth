#!/usr/bin/env bash
# Build the production image and save it for deploy.yml to ship.
#
# Usage: build.sh <branch|tag|local>
set -euo pipefail

if [ "$#" -ne 1 ]; then
  echo "usage: $0 <branch|tag|local>" >&2
  exit 64
fi
branch=$1

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
out=/tmp/metatooth-api/deployment

rm -rf /tmp/metatooth-api
mkdir -p "$out"

if [ "$branch" = "local" ]; then
  repo=$(dirname "$(dirname "$here")")
else
  repo=/tmp/metatooth-api/source
  git clone https://github.com/metatooth/metatooth.git "$repo"
  git -C "$repo" checkout "$branch"
fi

version=$(git -C "$repo" rev-parse --short=7 HEAD)
if [ -n "$(git -C "$repo" status --porcelain -- api)" ]; then
  version="${version}-dirty"
fi

docker build --platform linux/amd64 --target production \
  -t "metatooth_api:${version}" "${repo}/api"
docker save "metatooth_api:${version}" | gzip > "${out}/metatooth_api.tar.gz"
echo "$version" > "${out}/version"

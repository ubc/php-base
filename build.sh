#!/usr/bin/env bash
# Build one php image from the docker-library/php recipe, pinned to a php.net release.
# Usage: build.sh <series> <distro> <variant> <version> <sha256> [--push]
# The recipe (Dockerfile + docker-php-ext-* helpers) is identical to the official image; only
# PHP_VERSION / PHP_URL / PHP_ASC_URL / PHP_SHA256 are overridden when upstream has not caught up.
# The recipe's own GPG verification of the tarball stays in force.
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh
series=$1 distro=$2 variant=$3 version=$4 sha=$5 push=${6:-}
tag=$(tag_for "$version" "$distro" "$variant")

work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
git clone -q --depth 1 "https://github.com/docker-library/php.git" "$work/dl"
src="$work/dl/${series}/${distro}/${variant}"
[ -f "$src/Dockerfile" ] || { echo "no recipe at ${series}/${distro}/${variant}" >&2; exit 1; }

recipe_version=$(sed -n 's/^ENV PHP_VERSION //p' "$src/Dockerfile")
if [ "$recipe_version" != "$version" ]; then
  echo "recipe is at ${recipe_version}; overriding to ${version}" >&2
  url="https://www.php.net/distributions/php-${version}.tar.xz"
  sed -i.bak \
    -e "s|^ENV PHP_VERSION .*|ENV PHP_VERSION ${version}|" \
    -e "s|^ENV PHP_URL=.*|ENV PHP_URL=\"${url}\" PHP_ASC_URL=\"${url}.asc\"|" \
    -e "s|^ENV PHP_SHA256=.*|ENV PHP_SHA256=\"${sha}\"|" "$src/Dockerfile"
  rm -f "$src/Dockerfile.bak"
fi
grep -q "PHP_SHA256=\"${sha}\"" "$src/Dockerfile" || { echo "sha256 mismatch after override" >&2; exit 1; }

docker build --pull \
  --label "org.opencontainers.image.source=https://github.com/ubc/php-base" \
  --label "org.opencontainers.image.version=${version}" \
  -t "${IMAGE_REPO}:${tag}" "$src"

got=$(docker run --rm "${IMAGE_REPO}:${tag}" php -r 'echo PHP_VERSION;')
[ "$got" = "$version" ] || { echo "built ${got}, expected ${version}" >&2; exit 1; }

# Rehearsal check: same module list as the official image, when Docker Hub already has this version.
if docker pull -q "php:${tag}" >/dev/null 2>&1; then
  diff <(docker run --rm "php:${tag}" php -m | sort) <(docker run --rm "${IMAGE_REPO}:${tag}" php -m | sort) \
    && echo "php -m matches official php:${tag}"
fi
[ "$push" = "--push" ] && docker push "${IMAGE_REPO}:${tag}"
echo "built ${IMAGE_REPO}:${tag}"

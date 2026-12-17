# Shared helpers. Source this file; do not execute it.
# tag_for <version> <distro> <variant> -> image tag matching the official php image naming:
#   trixie (Debian default) -> 8.3.37-fpm ; others -> 8.3.37-cli-alpine3.25
DEFAULT_DISTRO="trixie"
IMAGE_REPO="${IMAGE_REPO:-ghcr.io/ubc/php}"

tag_for() {
  local version="$1" distro="$2" variant="$3"
  if [ "$distro" = "$DEFAULT_DISTRO" ]; then
    echo "${version}-${variant}"
  else
    echo "${version}-${variant}-${distro}"
  fi
}

# release_info <series> -> "<version> <sha256 of tar.xz>" from php.net (available at release time,
# before Docker Hub or the docker-library recipe catch up).
release_info() {
  local series="$1"
  curl -fsSL "https://www.php.net/releases/index.php?json&version=${series}" |
    jq -r '[.version, (.source[] | select(.filename | endswith(".tar.xz")) | .sha256)] | @tsv'
}

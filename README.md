# php-base

PHP base images built straight from the [docker-library/php](https://github.com/docker-library/php)
recipe, pinned to a php.net release, published to `ghcr.io/ubc/php`. Used when Docker Hub's official
`php` image lags a security release by hours.

- `matrix.json` lists series / distro / variant. Tags follow the official naming (`8.3.38-fpm`, `8.3.38-cli-alpine3.25`).
- `resolve.sh` reads php.net's release JSON and lists matrix entries whose tag is missing.
- `build.sh` clones the recipe, overrides `PHP_VERSION/URL/ASC_URL/SHA256` if upstream is behind (the recipe's GPG check stays), builds, checks `php -v`, and compares `php -m` with the official image when it exists.
- The workflow polls every 10 min; `workflow_dispatch` with `force` rehearses.

If a release is signed by a new key, the build fails at GPG verification: update `GPG_KEYS` from upstream, don't skip the check.
Switch apps back to `php:<ver>` once Docker Hub catches up.

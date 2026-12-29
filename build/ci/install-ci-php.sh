#!/usr/bin/env bash
# File: build/ci/install-ci-php.sh
#
# Install a sury.org PHP CLI inside the pinned AWVP CI image, whose Debian
# Bookworm php-cli is PHP 8.2. Usage: bash build/ci/install-ci-php.sh 8.5
set -euo pipefail

series="${1:-}"
case "${series}" in
    8.5|8.6) ;;
    *) echo "Usage: $0 8.5|8.6" >&2; exit 2 ;;
esac

export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install --yes -qq --no-install-recommends ca-certificates curl gnupg >/dev/null
curl -fsSL https://packages.sury.org/php/apt.gpg -o /usr/share/keyrings/deb.sury.org-php.gpg
echo "deb [signed-by=/usr/share/keyrings/deb.sury.org-php.gpg] https://packages.sury.org/php/ bookworm main" \
    > /etc/apt/sources.list.d/php-sury.list
apt-get update -qq
apt-get install --yes -qq --no-install-recommends "php${series}-cli" >/dev/null
rm -rf /var/lib/apt/lists/*

update-alternatives --set php "/usr/bin/php${series}" >/dev/null 2>&1 || ln -sf "/usr/bin/php${series}" /usr/local/bin/php
hash -r

actual="$(php -r 'echo PHP_MAJOR_VERSION, ".", PHP_MINOR_VERSION;')"
if [[ "${actual}" != "${series}" ]]; then
    echo "Expected PHP ${series}, found ${actual} ($(command -v php))." >&2
    exit 1
fi
php --version | sed -n '1p'

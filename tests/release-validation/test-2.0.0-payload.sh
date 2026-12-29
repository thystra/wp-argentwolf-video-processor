#!/usr/bin/env bash
set -Eeuo pipefail

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
PAYLOAD="$ROOT/tests/release-validation/payloads/2.0.0"

[[ -f "$PAYLOAD/payload.sh" ]] || fail '2.0.0 payload definition is missing.'
bash -n "$PAYLOAD/payload.sh"

# shellcheck disable=SC1090
AWVP_RC_CANDIDATE_SHA256="$(printf '0%.0s' {1..64})" source "$PAYLOAD/payload.sh"

[[ "$PAYLOAD_ID" == '2.0.0' ]] || fail '2.0.0 payload ID drifted.'
[[ "$CANDIDATE_VERSION" == '2.0.0' ]] || fail '2.0.0 candidate version drifted.'
[[ "$CANDIDATE_ARTIFACT" == 'argentwolf-video-processor-2.0.0.zip' ]] || fail '2.0.0 candidate artifact drifted.'
[[ "$BASE_VERSION" == '1.0.0' ]] || fail '2.0.0 public upgrade base drifted.'
[[ "$CANDIDATE_STABLE_TAG" == '2.0.0' ]] || fail 'Final 2.0.0 must declare Stable tag 2.0.0.'
[[ "${#PLUGIN_CHECK_ALLOWED_CODES[@]}" -eq 0 ]] || fail 'Final 2.0.0 must not allow a prerelease Stable tag mismatch.'

phase_present() {
    local needle="$1"
    shift
    local item
    for item in "$@"; do
        [[ "$item" == "$needle" ]] && return 0
    done
    return 1
}

matrix_has() {
    local needle="$1" entry
    for entry in "${MATRIX[@]}"; do
        [[ "$entry" == "$needle|"* ]] && return 0
    done
    return 1
}
matrix_has 'wp72-mariadb1011' || fail '2.0.0 matrix omits WordPress 7.2 with MariaDB.'
matrix_has 'wp72-mysql80' || fail '2.0.0 matrix omits WordPress 7.2 with MySQL.'
matrix_has "$PLUGIN_CHECK_CASE" || fail '2.0.0 Plugin Check case is not in the matrix.'

phase_present 'assert-livefix.php' "${CLEAN_PHASES[@]}" \
    || fail '2.0.0 clean matrix omits managed-PeerTube livefix qualification.'
phase_present 'assert-livefix.php' "${UPGRADE_POST_PHASES[@]}" \
    || fail '2.0.0 upgrade matrix omits managed-PeerTube livefix qualification.'
! phase_present 'assert-external-embedding.php' "${CLEAN_PHASES[@]}" \
    || fail '2.0.0 clean matrix retained deferred generic external-video qualification.'
! phase_present 'assert-external-embedding.php' "${UPGRADE_POST_PHASES[@]}" \
    || fail '2.0.0 upgrade matrix retained deferred generic external-video qualification.'
[[ ! -e "$PAYLOAD/assert-external-embedding.php" ]] \
    || fail '2.0.0 payload still ships the deferred generic external-video assertion.'

for phase in \
    "${UPGRADE_PRE_PHASES[@]}" \
    "${UPGRADE_POST_PHASES[@]}" \
    "${CLEAN_PHASES[@]}" \
    "${UNINSTALL_PHASES[@]}"; do
    [[ "$phase" != */* ]] || fail "Payload phase must be a basename: $phase"
    [[ -f "$PAYLOAD/$phase" ]] || fail "2.0.0 payload phase missing: $phase"
done

echo 'AWVP 2.0.0 release-validation payload contract test passed.'

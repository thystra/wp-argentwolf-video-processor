# AWVP release-validation payload: 2.0.0
# Sourced by tests/release-validation/run.sh.
#
# The final candidate hash is intentionally operator-pinned at invocation time
# until the exact canonical Forgejo artifact is selected. The harness refuses
# to run when AWVP_RC_CANDIDATE_SHA256 is absent.
# Final 2.0.0 requires Stable tag 2.0.0; no prerelease mismatch is allowed.
# The upgrade base stays the exact public WordPress.org 1.0.0 package.

PAYLOAD_ID="2.0.0"
PLUGIN_SLUG="argentwolf-video-processor"
PLUGIN_ROOT="argentwolf-video-processor"
PLUGIN_MAIN="argentwolf-video-processor.php"
DB_VERSION_OPTION="argent_video_processor_db_version"

CANDIDATE_ARTIFACT="${AWVP_RC_CANDIDATE_ARTIFACT:-argentwolf-video-processor-2.0.0.zip}"
CANDIDATE_SHA256="${AWVP_RC_CANDIDATE_SHA256:-}"
CANDIDATE_VERSION="2.0.0"
CANDIDATE_STABLE_TAG="2.0.0"
CANDIDATE_DB_VERSION="2"
CANDIDATE_MODEL_DB_VERSION="3"

BASE_ARTIFACT="argentwolf-video-processor-1.0.0.zip"
BASE_SHA256="7bbafd11c4d1f2805cfe66bb448ddac656eecc8bb2d2d12adf23a7173225468e"
BASE_VERSION="1.0.0"
BASE_DB_VERSION="2"

PLUGIN_CHECK_VERSION="2.1.0"
PLUGIN_CHECK_SHA256="6ff4bd2145f3befcf907df158cc466b1649dafed5686de8369907403c3013fc4"
PLUGIN_CHECK_CASE="wp72-mariadb1011"
PLUGIN_CHECK_FORMAT="strict-table"
PLUGIN_CHECK_STATIC_MODES=(new)
PLUGIN_CHECK_RUNTIME_MODES=(new update)
# Final 2.0.0 is the WordPress.org stable tag, so no Plugin Check finding is
# allowed; every ERROR/WARNING finding is release-blocking.
PLUGIN_CHECK_ALLOWED_CODES=()

DEBUG_PATTERN='argentwolf-video-processor|ArgentVideo|argent_video_|argentwolf_video_processor'

WP64_IMAGE="wordpress:6.4.2-php8.1-apache@sha256:edb987c81a75daa2cde1520b307ef7b8490864301468b564cdb61b58f920dc1c"
CLI81_IMAGE="wordpress:cli-php8.1@sha256:ab5fb76caa861f32c21e1d95a057f52007f4af7130fb16a0f68874dabe0549a4"
MDB106_IMAGE="mariadb:10.6.27@sha256:4066a44f4a0143c310fbe6972c254bbbb7a844a2be1418831a987fdbbc8ff8bd"
WP71_IMAGE="wordpress:7.1.0-php8.3-apache@sha256:65919a9ca10940feb10d9400fead0d639bf86241f47c91e2b9ea4703aa8452cf"
WP72_IMAGE="wordpress:7.2.0-php8.5-apache@sha256:3c32072a5633d6bb7ecaa3ed81f55c340c591523ea72622e53a1c8ab9b4f0f07"
CLI85_IMAGE="wordpress:cli-php8.5@sha256:dad6b68666e92fc17b28ea4ac87f5385f60c9a5904e79c8f5340e1051145755f"
CLI83_IMAGE="wordpress:cli-php8.3@sha256:2b5e9d4d3e51909dca1aaa4732e9f5e5bf0377c2114dbd8ff39f060bff202586"
MDB1011_IMAGE="mariadb:10.11.18@sha256:de61fed4a40d3842f3ee09944ba52792156cfd9adf489b2cc670fc6ded28df8d"
MYSQL80_IMAGE="mysql:8.0@sha256:7dcddc01f13bab2f15cde676d44d01f61fc9f99fe7785e86196dfc07d358ae2b"

MATRIX=(
    "wp64-mariadb106|$WP64_IMAGE|$CLI81_IMAGE|$MDB106_IMAGE|mariadb"
    "wp71-mariadb1011|$WP71_IMAGE|$CLI83_IMAGE|$MDB1011_IMAGE|mariadb"
    "wp71-mysql80|$WP71_IMAGE|$CLI83_IMAGE|$MYSQL80_IMAGE|mysql"
    "wp72-mariadb1011|$WP72_IMAGE|$CLI85_IMAGE|$MDB1011_IMAGE|mariadb"
    "wp72-mysql80|$WP72_IMAGE|$CLI85_IMAGE|$MYSQL80_IMAGE|mysql"
)

UPGRADE_PRE_PHASES=(
    seed-upgrade.php
)

UPGRADE_POST_PHASES=(
    assert-upgrade.php
    assert-legacy-migration.php
    assert-new-block.php
    assert-diagnostics.php
    assert-livefix.php
    assert-repeat-repair.php
)

CLEAN_PHASES=(
    assert-clean.php
    assert-new-block.php
    assert-diagnostics.php
    assert-livefix.php
    assert-repeat-repair.php
)

UNINSTALL_PHASES=(
    assert-uninstall.php
)

TEST_ENV=(
    "AWVP_TEST_CANDIDATE_VERSION=$CANDIDATE_VERSION"
    "AWVP_TEST_BASE_VERSION=$BASE_VERSION"
    "AWVP_TEST_CANDIDATE_DB_VERSION=$CANDIDATE_DB_VERSION"
    "AWVP_TEST_CANDIDATE_MODEL_DB_VERSION=$CANDIDATE_MODEL_DB_VERSION"
    "AWVP_TEST_BASE_DB_VERSION=$BASE_DB_VERSION"
    "AWVP_TEST_SUCCESS_RETENTION=10"
    "AWVP_TEST_ERROR_RETENTION=100"
)

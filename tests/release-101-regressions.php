<?php
/** Regression tests for the 1.0.1 fixes folded into 2.0.0. */
declare(strict_types=1);

namespace ArgentVideo {
    final class Awvp_Regression_Die extends \RuntimeException
    {
        public function __construct(string $message, public readonly int $status)
        {
            parent::__construct($message);
        }
    }
    final class Awvp_Regression_Redirect extends \RuntimeException
    {
    }
}

namespace {
    define('ABSPATH', __DIR__ . '/');
    define('ARGENT_VIDEO_DIR', dirname(__DIR__) . '/');
    define('ARGENT_VIDEO_URL', 'https://example.test/wp-content/plugins/argentwolf-video-processor/');
    define('ARGENT_VIDEO_VERSION', 'test');

    $GLOBALS['awvp_reg_urls'] = array('https://example.test/uploads/original.mp4' => 20);
    $GLOBALS['awvp_reg_caps'] = array();
    $GLOBALS['awvp_reg_types'] = array(20 => 'attachment');
    $GLOBALS['awvp_reg_calls'] = array();
    $GLOBALS['awvp_reg_meta'] = array();

    function attachment_url_to_postid(string $url): int { return (int) ($GLOBALS['awvp_reg_urls'][$url] ?? 0); }
    function get_post_meta(int $id, string $key, bool $single = true): mixed { unset($single); return $GLOBALS['awvp_reg_meta'][$id][$key] ?? ''; }
    function get_post_mime_type(int $id): string { unset($id); return 'video/mp4'; }
    function absint(mixed $v): int { return abs((int) $v); }
    function get_post_type(int $id): string|false { return $GLOBALS['awvp_reg_types'][$id] ?? false; }
    function current_user_can(string $cap, mixed ...$args): bool
    {
        $key = $cap . (isset($args[0]) ? ':' . $args[0] : '');
        return (bool) ($GLOBALS['awvp_reg_caps'][$key] ?? false);
    }
    function wp_nonce_url(string $url, string $action = ''): string { unset($action); return $url; }
    function admin_url(string $path = ''): string { return 'https://example.test/wp-admin/' . $path; }
    function check_admin_referer(string $action = ''): int { $GLOBALS['awvp_reg_calls'][] = 'nonce:' . $action; return 1; }
    function wp_die(string $message = '', string $title = '', array $args = array()): never
    {
        unset($title);
        throw new \ArgentVideo\Awvp_Regression_Die($message, (int) ($args['response'] ?? 0));
    }
    function wp_safe_redirect(string $url): bool { unset($url); throw new \ArgentVideo\Awvp_Regression_Redirect('redirect'); }
    function add_query_arg(array $args, string $url): string { unset($args); return $url; }
    function update_post_meta(int $id, string $key, mixed $value): bool { $GLOBALS['awvp_reg_meta'][$id][$key] = $value; return true; }
    function esc_url(string $v): string { return htmlspecialchars($v, ENT_QUOTES); }
    function esc_attr(string $v): string { return htmlspecialchars($v, ENT_QUOTES); }
    function esc_html(string $v): string { return htmlspecialchars($v, ENT_QUOTES); }
    function esc_html__(string $v, string $d = ''): string { unset($d); return htmlspecialchars($v, ENT_QUOTES); }
    function __(string $v, string $d = ''): string { unset($d); return $v; }
    function wp_trim_words(string $v): string { return $v; }
    function wp_register_script(string $h, string $s, array $d = array(), string|bool|null $v = false, array|bool $a = array()): bool { unset($h, $s, $d, $v, $a); return true; }
    function wp_enqueue_script(string $h): void { unset($h); }

    require_once dirname(__DIR__) . '/includes/Player.php';
    require_once dirname(__DIR__) . '/includes/Renderer.php';
    require_once dirname(__DIR__) . '/includes/Admin.php';

    $assert = static function (bool $ok, string $message): void {
        if (! $ok) { fwrite(STDERR, "FAIL: {$message}
"); exit(1); }
    };

    // --- [video] shortcode with format-specific attributes (1.0.1 fix). ---
    $GLOBALS['awvp_reg_meta'][20]['_argent_video_outputs'] = array(
        'mp4' => array('url' => 'https://example.test/awvp/video.mp4', 'mime' => 'video/mp4'),
        'hls' => array('url' => 'https://example.test/awvp/hls/master.m3u8', 'mime' => 'application/vnd.apple.mpegurl'),
    );
    $renderer = new \ArgentVideo\Renderer(new \ArgentVideo\Player());
    $original = '<video controls src="https://example.test/uploads/original.mp4"></video>';
    // WordPress passes every attribute and defaults unused ones to ''.
    foreach (array('mp4', 'webm', 'm4v', 'ogv') as $format) {
        $atts = array('src' => '', 'mp4' => '', 'webm' => '', 'm4v' => '', 'ogv' => '', 'flv' => '');
        $atts[$format] = 'https://example.test/uploads/original.mp4';
        $out = $renderer->render_shortcode($original, $atts);
        $assert(str_contains($out, 'data-argent-hls='), "[video {$format}=...] did not use generated derivatives.");
    }
    $out = $renderer->render_shortcode($original, array('src' => 'https://example.test/uploads/original.mp4', 'mp4' => ''));
    $assert(str_contains($out, 'data-argent-hls='), '[video src=...] did not use generated derivatives.');
    $out = $renderer->render_shortcode($original, array('src' => '', 'mp4' => 'https://example.test/uploads/unknown.mp4'));
    $assert($out === $original, '[video] with an unknown source was rewritten.');

    $bridge_source = (string) file_get_contents(dirname(__DIR__) . '/includes/Legacy_Video_Serving_Bridge.php');
    $assert(str_contains($bridge_source, "array('src', 'mp4', 'webm', 'm4v', 'ogv', 'flv')"), 'Legacy serving bridge lost the format-specific [video] lookup.');

    // --- Per-attachment edit_post checks for queue and cancel (1.0.1 fix). ---
    $admin = (new \ReflectionClass(\ArgentVideo\Admin::class))->newInstanceWithoutConstructor();
    $column = static function (\ArgentVideo\Admin $admin): string {
        ob_start();
        $admin->media_column('argent_video_status', 20);
        return (string) ob_get_clean();
    };

    $GLOBALS['awvp_reg_meta'][20]['_argent_video_status'] = 'queued';

    $GLOBALS['awvp_reg_caps'] = array('upload_files' => true, 'edit_post:20' => true);
    $html = $column($admin);
    $assert(str_contains($html, 'argent_video_queue_attachment'), 'Editor of the attachment lost the Queue link.');
    $assert(str_contains($html, 'argent_video_cancel_attachment'), 'Editor of the attachment lost the Cancel link.');

    $GLOBALS['awvp_reg_caps'] = array('upload_files' => true, 'edit_post:20' => false);
    $html = $column($admin);
    $assert(! str_contains($html, 'argent_video_queue_attachment'), 'Queue link shown to a user who cannot edit the attachment.');
    $assert(! str_contains($html, 'argent_video_cancel_attachment'), 'Cancel link shown to a user who cannot edit the attachment.');

    $run = static function (callable $fn): string {
        $GLOBALS['awvp_reg_calls'] = array();
        try {
            $fn();
        } catch (\ArgentVideo\Awvp_Regression_Die $e) {
            return 'die:' . $e->status;
        } catch (\ArgentVideo\Awvp_Regression_Redirect $e) {
            return 'redirect';
        } catch (\Error $e) {
            // Admin's typed dependencies are not initialized in this test; reaching
            // them proves the permission checks let an authorized editor through.
            return 'passed-permission-checks:' . $e::class;
        }
        return 'returned';
    };

    foreach (array('queue_action', 'cancel_action') as $action) {
        $_GET['attachment_id'] = '20';

        $GLOBALS['awvp_reg_caps'] = array('upload_files' => true, 'edit_post:20' => false);
        $GLOBALS['awvp_reg_types'][20] = 'attachment';
        $result = $run(static fn () => $admin->{$action}());
        $assert($result === 'die:403', "{$action} did not reject a user who cannot edit the attachment (got {$result}).");
        $assert(! in_array('enqueue:20', $GLOBALS['awvp_reg_calls'], true) && ! in_array('cancel:20', $GLOBALS['awvp_reg_calls'], true), "{$action} changed processing state for a user who cannot edit the attachment.");

        $GLOBALS['awvp_reg_caps'] = array('upload_files' => true, 'edit_post:20' => true);
        $GLOBALS['awvp_reg_types'][20] = 'post';
        $result = $run(static fn () => $admin->{$action}());
        $assert($result === 'die:403', "{$action} accepted an ID that is not an attachment (got {$result}).");

        $GLOBALS['awvp_reg_types'][20] = 'attachment';
        $result = $run(static fn () => $admin->{$action}());
        $assert(str_starts_with($result, 'passed-permission-checks:'), "{$action} did not proceed for a user who can edit the attachment (got {$result}).");
    }

    fwrite(STDOUT, "AWVP 1.0.1 shortcode and permission regression tests passed.
");
}

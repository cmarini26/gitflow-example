<?php
/**
 * gitflow-example — a one-page app that tells you which environment you are looking at.
 *
 * Environment comes from APP_ENV (set by docker-compose locally, by scripts/deploy.sh elsewhere).
 * Release info comes from ../release.json (written at deploy time) or, locally, from .git.
 */
error_log("test error -> check this out");
//throw new Exception("Something went wrong");
$root    = dirname(__DIR__);
$env     = getenv('APP_ENV') ?: 'local';
$greeting = getenv('APP_GREETING') ?: 'Hello from the gitflow demo';
$version = trim(@file_get_contents("$root/VERSION") ?: 'unknown');

$release = ['branch' => '?', 'commit' => '?', 'deployed_at' => null];

if (is_file("$root/release.json")) {
    // Deployed environment: the deploy script recorded what it shipped.
    $release = array_merge($release, json_decode(file_get_contents("$root/release.json"), true) ?: []);
} elseif (is_file("$root/.git/HEAD")) {
    // Local working copy: read the checked-out branch and commit straight from .git.
    $head = trim(file_get_contents("$root/.git/HEAD"));
    if (str_starts_with($head, 'ref: ')) {
        $ref = substr($head, 5);
        $release['branch'] = preg_replace('#^refs/heads/#', '', $ref);
        if (is_file("$root/.git/$ref")) {
            $release['commit'] = trim(file_get_contents("$root/.git/$ref"));
        } elseif (is_file("$root/.git/packed-refs")) {
            foreach (file("$root/.git/packed-refs") as $line) {
                if (str_ends_with(trim($line), " $ref")) {
                    $release['commit'] = strtok($line, ' ');
                }
            }
        }
    } else {
        $release['branch'] = '(detached)';
        $release['commit'] = $head;
    }
}

$colors = [
    'local'      => '#6b7280',
    'dev'        => '#2563eb',
    'staging'    => '#ea580c',
    'production' => '#16a34a',
];
$color = $colors[$env] ?? '#6b7280';
$short = substr($release['commit'], 0, 7);

function e(?string $s): string { return htmlspecialchars((string) $s, ENT_QUOTES); }
?>
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>[<?= e(strtoupper($env)) ?>] gitflow-example</title>
  <style>
    body { margin: 0; font-family: system-ui, sans-serif; background: #f8fafc; color: #0f172a; }
    .banner { background: <?= $color ?>; color: #fff; padding: 2rem; text-align: center; }
    .banner h1 { margin: 0; font-size: 3rem; letter-spacing: .1em; }
    main { max-width: 40rem; margin: 2rem auto; padding: 0 1rem; }
    .greeting { font-size: 1.75rem; margin-bottom: 1.5rem; }
    dl { display: grid; grid-template-columns: max-content 1fr; gap: .5rem 1.5rem; }
    dt { font-weight: 600; color: #475569; }
    dd { margin: 0; font-family: ui-monospace, monospace; }
  </style>
</head>
<body>
  <div class="banner"><h1><?= e(strtoupper($env)) ?></h1></div>
  <main>
    <p class="greeting"><?= e($greeting) ?></p>
    <dl>
      <dt>Version</dt>  <dd><?= e($version) ?></dd>
      <dt>Branch</dt>   <dd><?= e($release['branch']) ?></dd>
      <dt>Commit</dt>   <dd><?= e($short) ?></dd>
      <dt>Deployed</dt> <dd><?= e($release['deployed_at'] ?? 'not deployed (working copy)') ?></dd>
    </dl>
  </main>
  <div style="max-width: 40rem; margin: 2rem auto; padding: 0 1rem; font-size: .875rem; color: #475569;">
    This is some work. Workflow testing...
  </div>
</body>
</html>

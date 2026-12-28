<?php
declare(strict_types=1);

header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store, max-age=0');

$storeFile = __DIR__ . '/live-players.json';
$ttlSeconds = 600; // 10 minutes
$maxPlayers = 200;

function readPlayers(string $file, int $ttl): array {
    if (!is_file($file)) {
        return [];
    }
    $raw = @file_get_contents($file);
    if ($raw === false) {
        return [];
    }
    $data = json_decode($raw, true);
    if (!is_array($data)) {
        return [];
    }
    $now = time();
    $active = [];
    foreach ($data as $id => $entry) {
        if (!is_array($entry)) {
            continue;
        }
        $last = (int)($entry['lastSeen'] ?? 0);
        if (($now - $last) <= $ttl) {
            $active[$id] = $entry;
        }
    }
    return $active;
}

function cleanText(string $val, int $maxLen): string {
    $val = trim(strip_tags($val));
    $val = preg_replace('/[\x00-\x1F\x7F]+/u', '', $val) ?? '';
    return mb_substr($val, 0, $maxLen);
}

$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

if ($method === 'GET') {
    $active = readPlayers($storeFile, $ttlSeconds);
    $list = [];
    foreach ($active as $p) {
        $list[] = [
            'name' => $p['name'] ?? 'Joueur',
            'game' => $p['game'] ?? '',
            'twitch' => $p['twitch'] ?? '',
            'version' => $p['version'] ?? '45',
            'lastSeen' => (int)($p['lastSeen'] ?? 0),
        ];
    }
    usort($list, fn($a, $b) => $b['lastSeen'] <=> $a['lastSeen']);
    echo json_encode([
        'count' => count($list),
        'players' => $list,
    ], JSON_UNESCAPED_UNICODE);
    exit;
}

if ($method === 'POST') {
    $body = file_get_contents('php://input');
    $input = json_decode($body ?: '', true);
    if (!is_array($input)) {
        http_response_code(400);
        echo json_encode(['error' => 'Invalid JSON']);
        exit;
    }

    $id = preg_replace('/[^a-zA-Z0-9_-]/', '', (string)($input['id'] ?? ''));
    if (strlen($id) < 8 || strlen($id) > 64) {
        http_response_code(400);
        echo json_encode(['error' => 'Invalid id']);
        exit;
    }

    $name = cleanText((string)($input['name'] ?? ''), 32);
    if ($name === '') {
        http_response_code(400);
        echo json_encode(['error' => 'Missing name']);
        exit;
    }

    $game = cleanText((string)($input['game'] ?? ''), 48);
    $version = cleanText((string)($input['version'] ?? '45'), 16);

    $twitchRaw = trim((string)($input['twitch'] ?? ''));
    $twitchRaw = preg_replace('#^https?://(www\.)?twitch\.tv/#i', '', $twitchRaw) ?? '';
    $twitchRaw = ltrim(explode('/', $twitchRaw)[0] ?? '', '@');
    $twitch = preg_match('/^[a-zA-Z0-9_]{3,25}$/', $twitchRaw) ? strtolower($twitchRaw) : '';

    $fp = @fopen($storeFile, 'c+');
    if (!$fp) {
        http_response_code(500);
        echo json_encode(['error' => 'Storage unavailable']);
        exit;
    }

    flock($fp, LOCK_EX);
    $raw = stream_get_contents($fp);
    $data = json_decode($raw ?: '[]', true);
    if (!is_array($data)) {
        $data = [];
    }

    $now = time();
    foreach ($data as $k => $v) {
        if (!is_array($v) || ($now - (int)($v['lastSeen'] ?? 0)) > $ttlSeconds) {
            unset($data[$k]);
        }
    }

    if (!empty($input['stop'])) {
        unset($data[$id]);
    } else {
        if (count($data) >= $maxPlayers && !isset($data[$id])) {
            flock($fp, LOCK_UN);
            fclose($fp);
            http_response_code(429);
            echo json_encode(['error' => 'Player limit reached']);
            exit;
        }
        $data[$id] = [
            'name' => $name,
            'game' => $game,
            'twitch' => $twitch,
            'version' => $version,
            'lastSeen' => $now,
        ];
    }

    ftruncate($fp, 0);
    rewind($fp);
    fwrite($fp, json_encode($data, JSON_UNESCAPED_UNICODE));
    fflush($fp);
    flock($fp, LOCK_UN);
    fclose($fp);

    echo json_encode([
        'ok' => true,
        'count' => count($data),
    ]);
    exit;
}

http_response_code(405);
echo json_encode(['error' => 'Method not allowed']);

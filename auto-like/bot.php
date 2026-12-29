<?php
// Auto like bot: leaves a reaction under every new post of the channels it is an admin of.
//
// Run: BOT_TOKEN=123:abc php bot.php   (PHP 8.0+, no packages needed)

$token = getenv('BOT_TOKEN') ?: exit("Set BOT_TOKEN first\n"); // from @BotFather; never write it into the code
$api = getenv('TELEGRAM_API') ?: 'https://api.telegram.org'; // change only for your own Bot API server
$emojis = ['👍', '❤', '🔥']; // one of these, picked at random, per post

function call(string $method, array $params): mixed
{
    global $api, $token;
    $context = stream_context_create(['http' => [
        'method' => 'POST',
        'header' => 'Content-Type: application/json',
        'content' => json_encode($params),
        'timeout' => 60,
        'ignore_errors' => true, // read Telegram's answer on errors too
    ]]);
    $body = @file_get_contents("$api/bot$token/$method", false, $context);
    $answer = $body === false ? null : json_decode($body, true);
    if (!($answer['ok'] ?? false)) {
        throw new RuntimeException($answer['description'] ?? 'no answer');
    }
    return $answer['result'];
}

function react(array $post, string $emoji): void
{
    call('setMessageReaction', [
        'chat_id' => $post['chat']['id'],
        'message_id' => $post['message_id'],
        'reaction' => [['type' => 'emoji', 'emoji' => $emoji]],
    ]);
}

$offset = 0;
while (true) {
    try {
        // Long polling: Telegram answers as soon as there is a post, or after 50 seconds with nothing.
        $updates = call('getUpdates', ['offset' => $offset, 'timeout' => 50, 'allowed_updates' => ['channel_post']]);
    } catch (Exception $error) {
        fwrite(STDERR, 'getUpdates failed: ' . $error->getMessage() . "\n");
        sleep(5);
        continue;
    }
    foreach ($updates as $update) {
        $offset = $update['update_id'] + 1;
        $post = $update['channel_post'] ?? null;
        if (!$post) {
            continue;
        }
        try {
            react($post, $emojis[array_rand($emojis)]);
        } catch (Exception) {
            try {
                react($post, '👍'); // a channel may allow only some reactions; the thumb is the one most keep
            } catch (Exception $error) {
                fwrite(STDERR, 'reaction failed: ' . $error->getMessage() . "\n");
            }
        }
    }
}

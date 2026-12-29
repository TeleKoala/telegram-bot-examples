# Auto like bot: leaves a reaction under every new post of the channels it is an admin of.
#
# Run: $env:BOT_TOKEN = '123:abc'; pwsh bot.ps1   (PowerShell 7+, no modules needed)

$token = $env:BOT_TOKEN # from @BotFather; never write it into the code
if (-not $token) { throw 'Set BOT_TOKEN first' }
$api = if ($env:TELEGRAM_API) { $env:TELEGRAM_API } else { 'https://api.telegram.org' } # change only for your own Bot API server
$emojis = '👍', '❤', '🔥' # one of these, picked at random, per post

function Invoke-Bot($method, $params) {
    # Sent as bytes, so that emojis arrive as UTF-8. Throws when Telegram says no.
    $body = [Text.Encoding]::UTF8.GetBytes(($params | ConvertTo-Json -Depth 5 -Compress))
    (Invoke-RestMethod -Uri "$api/bot$token/$method" -Method Post -ContentType 'application/json' -Body $body -TimeoutSec 60).result
}

function Add-Reaction($post, $emoji) {
    $null = Invoke-Bot 'setMessageReaction' @{
        chat_id    = $post.chat.id
        message_id = $post.message_id
        reaction   = @(@{ type = 'emoji'; emoji = $emoji })
    }
}

$offset = 0
while ($true) {
    try {
        # Long polling: Telegram answers as soon as there is a post, or after 50 seconds with nothing.
        $updates = @(Invoke-Bot 'getUpdates' @{ offset = $offset; timeout = 50; allowed_updates = @('channel_post') })
    } catch {
        Write-Warning "getUpdates failed: $_"
        Start-Sleep -Seconds 5
        continue
    }
    foreach ($update in $updates) {
        $offset = $update.update_id + 1
        $post = $update.channel_post
        if (-not $post) { continue }
        try {
            Add-Reaction $post ($emojis | Get-Random)
        } catch {
            # A channel may allow only some reactions; the thumb is the one most keep.
            try { Add-Reaction $post '👍' } catch { Write-Warning "reaction failed: $_" }
        }
    }
}

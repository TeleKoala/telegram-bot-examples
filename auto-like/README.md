# 👍 Auto like bot

Leaves one reaction under every new post of the channels it is an admin of. It picks one of three emojis at random; if the channel does not allow that emoji, it falls back to 👍.

| Language | Run it | Needs |
|---|---|---|
| [Python](bot.py) | `BOT_TOKEN=123:abc python3 bot.py` | Python 3.8+ |
| [JavaScript](bot.mjs) | `BOT_TOKEN=123:abc node bot.mjs` | Node.js 18+ |
| [Go](bot.go) | `BOT_TOKEN=123:abc go run bot.go` | Go 1.21+ |
| [PHP](bot.php) | `BOT_TOKEN=123:abc php bot.php` | PHP 8.0+ |
| [Ruby](bot.rb) | `BOT_TOKEN=123:abc ruby bot.rb` | Ruby 3.0+ |

None of them needs a package.

## Set up

1. Create a bot at [@BotFather](https://t.me/BotFather) with `/newbot` and copy its token.
2. Start one of the files with the token in `BOT_TOKEN`.
3. Add the bot to your channel as an admin. It needs no special right.

Every new post now gets a reaction within a second or two.

## Change it

- **Other emojis:** edit the list at the top of the file. Telegram accepts only the emojis from [its reaction list](https://core.telegram.org/bots/api#reactiontypeemoji), and the channel must allow them. The heart is `❤` without the invisible colour character many keyboards add.
- **More than one reaction:** a bot can give one reaction per post. Run a second bot with its own token for a second one.
- **Groups too:** ask for `"message"` next to `"channel_post"` in `allowed_updates` and read `update.message`. In groups the bot must be allowed to see all messages: turn off privacy mode at @BotFather or make it an admin.

## Good to know

- Bots get no posts that were published before they joined or while nobody was polling for more than 24 hours.
- `TELEGRAM_API` is only for people who run their [own Bot API server](https://github.com/tdlib/telegram-bot-api); leave it unset otherwise.

## Rather not host it?

[@Koala_like1_bot](https://t.me/Koala_like1_bot?startchannel&admin=manage_chat) and its [eight siblings](https://telekoala.com/en/koala-bots/auto-like) do exactly this for free.

# 🐨 Telegram bot examples

**[🌿 telekoala.com](https://telekoala.com)** · [Free hosted bots](https://github.com/TeleKoala/koala-bots) · [Awesome Telegram lists](https://github.com/TeleKoala/awesome-telegram)

Small Telegram bots you can read in one sitting: one file each, no framework, only the language's standard library and the [Bot API](https://core.telegram.org/bots/api). The same bot is written in several languages so you can compare them line by line.

| Bot | What it does | Languages |
|---|---|---|
| [Auto like](auto-like) | Leaves a reaction under every new channel post | [Python](auto-like/bot.py) · [JavaScript](auto-like/bot.mjs) · [TypeScript](auto-like/bot.ts) · [Ruby](auto-like/bot.rb) · [Go](auto-like/bot.go) · [Rust](auto-like/rust/src/main.rs) · [C#](auto-like/bot.cs) · [Dart](auto-like/bot.dart) · [PHP](auto-like/bot.php) · [Perl](auto-like/bot.pl) · [Bash](auto-like/bot.sh) · [PowerShell](auto-like/bot.ps1) · [Clojure](auto-like/bot.clj) · [Nim](auto-like/bot.nim) |
| [Moderation](moderation) | Deletes links and join / leave messages in groups, with switches at the top | [Python](moderation/bot.py) · [JavaScript](moderation/bot.mjs) · [Ruby](moderation/bot.rb) |
| [Welcome](welcome) | Greets new group members by name | [Python](welcome/bot.py) · [JavaScript](welcome/bot.mjs) · [TypeScript](welcome/bot.ts) · [Ruby](welcome/bot.rb) · [Go](welcome/bot.go) |
| [Captcha](captcha) | Mutes newcomers until they tap a button, removes those who do not | [Python](captcha/bot.py) · [JavaScript](captcha/bot.mjs) · [Ruby](captcha/bot.rb) |
| [Repeat](repeat) | Posts the same message to a group every few hours | [Python](repeat/bot.py) · [JavaScript](repeat/bot.mjs) · [Go](repeat/bot.go) |

## Run one

1. Open [@BotFather](https://t.me/BotFather), send `/newbot` and copy the token.
2. Start the bot with the token in the environment, for example `BOT_TOKEN=123:abc python3 auto-like/bot.py`.
3. Add the bot to your channel or group; each bot's page says which rights it needs.

The token is read from `BOT_TOKEN` and never written into the code, so you cannot commit it by accident. Whoever has the token controls the bot.

## How they work

Every example uses long polling: it asks Telegram for news with `getUpdates` and Telegram answers as soon as something happens. That needs no domain, no certificate and no open port, so it runs on a laptop, a Raspberry Pi or the smallest server. Only one program can poll with the same token at a time.

## No server? Use ours

The same bots run for free at Telekoala: [@Koala_like1_bot](https://t.me/Koala_like1_bot?startchannel&admin=manage_chat) and [eighteen more](https://telekoala.com/en/koala-bots). One tap to add, nothing to host.

## License

[MIT](LICENSE). Copy, change and ship it.

---

🐨 From [Telekoala](https://telekoala.com), the koala's tree of Telegram bots, channels, groups and stickers. Your own channel, group or bot can have [its own little website](https://treehouse.im) too, free with [@TreehouseIMBot](https://t.me/TreehouseIMBot).

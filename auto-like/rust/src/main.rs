// Auto like bot: leaves a reaction under every new post of the channels it is an admin of.
//
// Run: BOT_TOKEN=123:abc cargo run --release   (inside this folder)
use serde_json::{json, Value};
use std::time::{Duration, SystemTime, UNIX_EPOCH};
use std::{env, thread};

const EMOJIS: [&str; 3] = ["👍", "❤", "🔥"]; // one of these, picked at random, per post

/// Sends one request to the Bot API and returns its result, or Telegram's reason for saying no.
fn call(bot: &str, method: &str, params: Value) -> Result<Value, String> {
    let response = ureq::post(&format!("{bot}/{method}"))
        .timeout(Duration::from_secs(60))
        .send_json(params);
    let answer: Value = match response {
        Ok(response) | Err(ureq::Error::Status(_, response)) => response.into_json().map_err(|error| error.to_string())?,
        Err(error) => return Err(error.to_string()),
    };
    if answer["ok"] == true {
        Ok(answer["result"].clone())
    } else {
        Err(answer["description"].to_string())
    }
}

fn react(bot: &str, post: &Value, emoji: &str) -> Result<Value, String> {
    call(bot, "setMessageReaction", json!({
        "chat_id": post["chat"]["id"],
        "message_id": post["message_id"],
        "reaction": [{ "type": "emoji", "emoji": emoji }],
    }))
}

fn main() {
    let token = env::var("BOT_TOKEN").expect("Set BOT_TOKEN first"); // from @BotFather; never write it into the code
    let api = env::var("TELEGRAM_API").unwrap_or("https://api.telegram.org".into()); // only for your own Bot API server
    let bot = format!("{api}/bot{token}");
    let mut offset = 0;
    loop {
        // Long polling: Telegram answers as soon as there is a post, or after 50 seconds with nothing.
        let updates = match call(&bot, "getUpdates", json!({ "offset": offset, "timeout": 50, "allowed_updates": ["channel_post"] })) {
            Ok(Value::Array(updates)) => updates,
            other => {
                eprintln!("getUpdates failed: {other:?}");
                thread::sleep(Duration::from_secs(5));
                continue;
            }
        };
        for update in updates {
            offset = update["update_id"].as_i64().unwrap_or(0) + 1;
            let post = &update["channel_post"];
            if post.is_null() {
                continue;
            }
            // Good enough for picking an emoji, and it saves a crate for random numbers.
            let pick = SystemTime::now().duration_since(UNIX_EPOCH).map_or(0, |time| time.subsec_nanos() as usize);
            if react(&bot, post, EMOJIS[pick % EMOJIS.len()]).is_err() {
                // A channel may allow only some reactions; the thumb is the one most keep.
                if let Err(error) = react(&bot, post, "👍") {
                    eprintln!("reaction failed: {error}");
                }
            }
        }
    }
}

// Auto like bot: leaves a reaction under every new post of the channels it is an admin of.
//
// Run: BOT_TOKEN=123:abc node bot.js   (Node.js 18+, no packages needed)

const TOKEN = process.env.BOT_TOKEN; // from @BotFather; never write it into the code
const API = process.env.TELEGRAM_API || "https://api.telegram.org"; // change only for your own Bot API server
const EMOJIS = ["👍", "❤", "🔥"]; // one of these, picked at random, per post

if (!TOKEN) throw new Error("Set BOT_TOKEN first");

async function call(method, params) {
  const response = await fetch(`${API}/bot${TOKEN}/${method}`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(params),
    signal: AbortSignal.timeout(60_000),
  });
  const answer = await response.json();
  if (!answer.ok) throw new Error(answer.description);
  return answer.result;
}

const react = (post, emoji) =>
  call("setMessageReaction", {
    chat_id: post.chat.id,
    message_id: post.message_id,
    reaction: [{ type: "emoji", emoji }],
  });

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

let offset = 0;
while (true) {
  let updates;
  try {
    // Long polling: Telegram answers as soon as there is a post, or after 50 seconds with nothing.
    updates = await call("getUpdates", { offset, timeout: 50, allowed_updates: ["channel_post"] });
  } catch (error) {
    console.error("getUpdates failed:", error.message);
    await sleep(5000);
    continue;
  }
  for (const update of updates) {
    offset = update.update_id + 1;
    const post = update.channel_post;
    if (!post) continue;
    try {
      await react(post, EMOJIS[Math.floor(Math.random() * EMOJIS.length)]);
    } catch {
      // A channel may allow only some reactions; the thumb is the one most keep.
      await react(post, "👍").catch((error) => console.error("reaction failed:", error.message));
    }
  }
}

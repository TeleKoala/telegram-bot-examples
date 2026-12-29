// Repeat bot: posts the same message to a group every few hours and removes the previous one.
//
// Run: BOT_TOKEN=123:abc CHAT_ID=@yourgroup node bot.mjs   (Node.js 18+, no packages needed)

// ---- Options -------------------------------------------------------------
const TEXT = "📜 Reminder: be kind, no spam, and read the pinned rules.";
const EVERY_HOURS = 6;
const DELETE_PREVIOUS = true; // keep only the newest copy in the chat
// --------------------------------------------------------------------------

const TOKEN = process.env.BOT_TOKEN; // from @BotFather; never write it into the code
const CHAT = process.env.CHAT_ID; // "@yourgroup", or a number like -1001234567890 for a private group
const API = process.env.TELEGRAM_API || "https://api.telegram.org"; // change only for your own Bot API server

if (!TOKEN || !CHAT) throw new Error("Set BOT_TOKEN and CHAT_ID first");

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

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

// No getUpdates here: this bot never listens, it only speaks.
let previous;
while (true) {
  try {
    const sent = await call("sendMessage", { chat_id: CHAT, text: TEXT });
    const old = previous;
    previous = sent.message_id;
    if (DELETE_PREVIOUS && old) await call("deleteMessage", { chat_id: CHAT, message_id: old });
  } catch (error) {
    console.error("could not post:", error.message);
  }
  await sleep(EVERY_HOURS * 3600 * 1000);
}

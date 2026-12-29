# Welcome bot: greets everyone who joins the group, by name.
#
# Run: BOT_TOKEN=123:abc ruby bot.rb   (Ruby 3.0+, no gems needed)
require "json"
require "net/http"

# ---- Options -------------------------------------------------------------
WELCOME = "Welcome, {name}! 👋 Glad you are here." # {name} becomes the first name
DELETE_PREVIOUS = true # keep only the newest welcome in the chat
# --------------------------------------------------------------------------

TOKEN = ENV.fetch("BOT_TOKEN") # from @BotFather; never write it into the code
API = ENV.fetch("TELEGRAM_API", "https://api.telegram.org") # change only for your own Bot API server
STATE = "welcome-state.json" # the newest welcome of each chat, kept across restarts

def call(method, **params)
  uri = URI("#{API}/bot#{TOKEN}/#{method}")
  answer = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", read_timeout: 60) do |http|
    JSON.parse(http.post(uri.path, params.to_json, "Content-Type" => "application/json").body)
  end
  raise answer["description"].to_s unless answer["ok"]
  answer["result"]
end

# chat id => message id of our newest welcome there
last = File.exist?(STATE) ? JSON.parse(File.read(STATE)) : {}
offset = 0
loop do
  # Long polling: Telegram answers as soon as there is a message, or after 50 seconds with nothing.
  updates = call("getUpdates", offset: offset, timeout: 50, allowed_updates: ["message"])
  updates.each do |update|
    offset = update["update_id"] + 1
    message = update["message"] or next
    # Several people can be added at once; other bots get no welcome.
    names = message.fetch("new_chat_members", []).reject { |member| member["is_bot"] }.map { |member| member["first_name"] }
    next if names.empty?
    chat = message["chat"]["id"]
    key = chat.to_s # JSON keys are text
    sent = call("sendMessage", chat_id: chat, text: WELCOME.sub("{name}") { names.join(", ") })
    previous, last[key] = last[key], sent["message_id"]
    File.write("#{STATE}.tmp", last.to_json)
    File.rename("#{STATE}.tmp", STATE) # swap in one step, so a crash never leaves half a file
    call("deleteMessage", chat_id: chat, message_id: previous) if DELETE_PREVIOUS && previous
  rescue StandardError => error
    warn "welcome failed: #{error.message}"
  end
rescue StandardError => error
  warn "getUpdates failed: #{error.message}"
  sleep 5
end

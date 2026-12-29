# Auto like bot: leaves a reaction under every new post of the channels it is an admin of.
#
# Run: BOT_TOKEN=123:abc ruby bot.rb   (Ruby 3.0+, no gems needed)
require "json"
require "net/http"

TOKEN = ENV.fetch("BOT_TOKEN") # from @BotFather; never write it into the code
API = ENV.fetch("TELEGRAM_API", "https://api.telegram.org") # change only for your own Bot API server
EMOJIS = %w[👍 ❤ 🔥].freeze # one of these, picked at random, per post

def call(method, **params)
  uri = URI("#{API}/bot#{TOKEN}/#{method}")
  answer = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", read_timeout: 60) do |http|
    JSON.parse(http.post(uri.path, params.to_json, "Content-Type" => "application/json").body)
  end
  raise answer["description"].to_s unless answer["ok"]
  answer["result"]
end

def react(post, emoji)
  call("setMessageReaction", chat_id: post["chat"]["id"], message_id: post["message_id"], reaction: [{ type: "emoji", emoji: emoji }])
end

offset = 0
loop do
  # Long polling: Telegram answers as soon as there is a post, or after 50 seconds with nothing.
  updates = call("getUpdates", offset: offset, timeout: 50, allowed_updates: ["channel_post"])
  updates.each do |update|
    offset = update["update_id"] + 1
    post = update["channel_post"] or next
    begin
      react(post, EMOJIS.sample)
    rescue StandardError
      react(post, "👍") # a channel may allow only some reactions; the thumb is the one most keep
    end
  rescue StandardError => error
    warn "reaction failed: #{error.message}"
  end
rescue StandardError => error
  warn "getUpdates failed: #{error.message}"
  sleep 5
end

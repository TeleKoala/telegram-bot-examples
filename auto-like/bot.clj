;; Auto like bot: leaves a reaction under every new post of the channels it is an admin of.
;;
;; Run: BOT_TOKEN=123:abc bb bot.clj   (Babashka, a single-file Clojure; nothing else needed)
(require '[babashka.http-client :as http]
         '[cheshire.core :as json])

(def token (or (System/getenv "BOT_TOKEN") (throw (ex-info "Set BOT_TOKEN first" {})))) ; from @BotFather; never write it into the code
(def api (or (System/getenv "TELEGRAM_API") "https://api.telegram.org")) ; change only for your own Bot API server
(def emojis ["👍" "❤" "🔥"]) ; one of these, picked at random, per post

(defn call [method params]
  (let [response (http/post (str api "/bot" token "/" method)
                            {:headers {"Content-Type" "application/json"}
                             :body (json/generate-string params)
                             :timeout 60000
                             :throw false}) ; read Telegram's answer on errors too
        answer (json/parse-string (:body response) true)]
    (when-not (:ok answer)
      (throw (ex-info (str (:description answer)) {})))
    (:result answer)))

(defn react [post emoji]
  (call "setMessageReaction" {:chat_id (get-in post [:chat :id])
                              :message_id (:message_id post)
                              :reaction [{:type "emoji" :emoji emoji}]}))

(loop [offset 0]
  ;; Long polling: Telegram answers as soon as there is a post, or after 50 seconds with nothing.
  (let [updates (try
                  (call "getUpdates" {:offset offset :timeout 50 :allowed_updates ["channel_post"]})
                  (catch Exception error
                    (println "getUpdates failed:" (ex-message error))
                    (Thread/sleep 5000)))]
    (doseq [post (keep :channel_post updates)]
      (try
        (react post (rand-nth emojis))
        (catch Exception _
          ;; A channel may allow only some reactions; the thumb is the one most keep.
          (try
            (react post "👍")
            (catch Exception error
              (println "reaction failed:" (ex-message error)))))))
    (recur (if (seq updates) (inc (:update_id (last updates))) offset))))

# Fetches a Slack conversation (and its thread replies) and turns it into plain
# text with all the links, ready for UrlExtractor + LinkImporter.
class SlackImporter
  MAX_MESSAGES = 2_000
  MAX_PAGES = 25

  Result = Struct.new(:content, :channel_name, :message_count, :thread_count, keyword_init: true)

  def self.call(token:, channel:, include_threads: true, client: nil)
    new(token: token, channel: channel, include_threads: include_threads, client: client).call
  end

  def initialize(token:, channel:, include_threads: true, client: nil)
    @client = client || SlackClient.new(token)
    @channel = SlackClient.channel_id(channel)
    @include_threads = include_threads
  end

  def call
    raise SlackClient::Error, "Falta el canal de Slack" if @channel.blank?

    channel_name = fetch_channel_name
    messages = fetch_messages
    thread_count = 0
    parts = []

    messages.each do |message|
      parts.concat(message_parts(message))
      next unless @include_threads && message["reply_count"].to_i.positive?

      replies = fetch_replies(message["ts"])
      thread_count += 1
      replies.each { |reply| parts.concat(message_parts(reply)) }
    end

    Result.new(
      content: parts.compact.join("\n"),
      channel_name: channel_name,
      message_count: messages.length,
      thread_count: thread_count
    )
  end

  private
    def fetch_channel_name
      @client.conversation_info(@channel).dig("channel", "name").presence ||
        @channel
    rescue SlackClient::Error
      @channel
    end

    def fetch_messages
      messages = []
      cursor = nil
      pages = 0

      loop do
        data = @client.conversation_history(channel: @channel, cursor: cursor)
        messages.concat(Array(data["messages"]))
        pages += 1
        cursor = data.dig("response_metadata", "next_cursor")
        break if cursor.blank? || !data["has_more"] || pages >= MAX_PAGES || messages.length >= MAX_MESSAGES
      end

      messages.first(MAX_MESSAGES)
    end

    def fetch_replies(ts)
      replies = []
      cursor = nil
      pages = 0

      loop do
        data = @client.conversation_replies(channel: @channel, ts: ts, cursor: cursor)
        replies.concat(Array(data["messages"]))
        pages += 1
        cursor = data.dig("response_metadata", "next_cursor")
        break if cursor.blank? || !data["has_more"] || pages >= 5 || replies.length >= 500
      end

      replies
    rescue SlackClient::Error
      []
    end

    def message_parts(message)
      parts = [ message["text"] ]
      Array(message["attachments"]).each do |attachment|
        parts << attachment["title_link"]
        parts << attachment["from_url"]
        parts << attachment["original_url"]
        parts << attachment["text"]
        parts << attachment["fallback"]
      end
      Array(message["blocks"]).each { |block| collect_block(block, parts) }
      parts.compact
    end

    def collect_block(value, parts)
      case value
      when Hash
        value.each do |key, child|
          parts << child if key == "url" && child.is_a?(String)
          collect_block(child, parts)
        end
      when Array
        value.each { |child| collect_block(child, parts) }
      when String
        parts << value if value.match?(%r{https?://}i)
      end
    end
end

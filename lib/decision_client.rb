# frozen_string_literal: true

require "json"
require "net/http"
require "uri"

class DecisionClient
  DEFAULT_API_URL = "https://api.typesafe.ai/v1/systemone"
  DEFAULT_MODEL = "jev-latest"
  DEFAULT_TIMEOUT = 5
  PROBABILITY_SUM_TOLERANCE = 0.02
  QUESTION_KEY = :decision

  class MissingApiKeyError < KeyError; end

  Result = Data.define(:ok, :probabilities, :latency_ms, :error) do
    def ok?
      ok
    end
  end

  def self.from_env(env: ENV, **kwargs)
    api_key = env.fetch("JEV_API_KEY").to_s.strip
    raise MissingApiKeyError, missing_key_message if api_key.empty?

    new(
      api_key: api_key,
      api_url: env.fetch("JEV_API_URL", DEFAULT_API_URL),
      model: env.fetch("JEV_MODEL", DEFAULT_MODEL),
      **kwargs
    )
  rescue KeyError
    raise MissingApiKeyError, missing_key_message
  end

  def self.missing_key_message
    <<~MSG.chomp
      JEV_API_KEY ortam değişkeni tanımlı değil.
      Kurulum:
        PowerShell: $env:JEV_API_KEY="anahtariniz"
        Bash/Zsh:   export JEV_API_KEY="anahtariniz"
      Örnek değişken şablonu için .env.example dosyasına bakabilirsiniz.
    MSG
  end

  def initialize(
    api_key:,
    api_url: DEFAULT_API_URL,
    model: DEFAULT_MODEL,
    timeout: DEFAULT_TIMEOUT,
    http_requester: nil,
    clock: nil,
    rng: Random.new
  )
    @api_key = api_key
    @uri = URI.parse(api_url)
    @model = model
    @timeout = timeout
    @http_requester = http_requester || method(:default_http_request)
    @clock = clock || -> { Process.clock_gettime(Process::CLOCK_MONOTONIC, :millisecond) }
    @rng = rng
  end

  def decide(question:, options:, context:)
    shuffled_options = options.shuffle(random: @rng)
    payload = build_payload(question: question, options: shuffled_options, context: context)
    expected_ids = options.map(&:id)

    started_at = @clock.call
    response = @http_requester.call(@uri, request_headers, JSON.generate(payload), @timeout)
    latency_ms = [(@clock.call - started_at).round, 0].max

    parse_and_validate(response, expected_ids, latency_ms)
  rescue Net::OpenTimeout, Net::ReadTimeout, Timeout::Error, SocketError,
         Errno::ECONNREFUSED, Errno::ECONNRESET, Errno::EHOSTUNREACH, OpenSSL::SSL::SSLError
    latency_ms = [(@clock.call - started_at).round, 0].max
    Result.new(ok: false, probabilities: nil, latency_ms: latency_ms, error: "model yanıtı alınamadı")
  end

  private

  def request_headers
    {
      "Authorization" => "Bearer #{@api_key}",
      "Content-Type" => "application/json",
      "Accept" => "application/json"
    }
  end

  def build_payload(question:, options:, context:)
    criteria = options.each_with_object({}) do |opt, acc|
      acc[opt.id] = "#{opt.label} — #{opt.description}"
    end

    {
      model: @model,
      state: context.to_s,
      questions: {
        QUESTION_KEY => {
          type: "choice",
          instructions: question.to_s,
          criteria: criteria
        }
      }
    }
  end

  def parse_and_validate(response, expected_ids, latency_ms)
    code = response.fetch(:code).to_i
    unless code.between?(200, 299)
      return Result.new(ok: false, probabilities: nil, latency_ms: latency_ms, error: "doğrulanamadı")
    end

    parsed = JSON.parse(response.fetch(:body).to_s, symbolize_names: true)
    raw_probs = parsed.dig(:answers, QUESTION_KEY, :probabilities)

    unless valid_probabilities?(raw_probs, expected_ids)
      return Result.new(ok: false, probabilities: nil, latency_ms: latency_ms, error: "doğrulanamadı")
    end

    normalized = expected_ids.each_with_object({}) do |id, acc|
      acc[id] = raw_probs.fetch(id).to_f
    end

    Result.new(ok: true, probabilities: normalized.freeze, latency_ms: latency_ms, error: nil)
  rescue JSON::ParserError, KeyError, TypeError
    Result.new(ok: false, probabilities: nil, latency_ms: latency_ms, error: "doğrulanamadı")
  end

  def valid_probabilities?(raw_probs, expected_ids)
    return false unless raw_probs.is_a?(Hash)
    return false unless raw_probs.keys.sort == expected_ids.sort

    values = raw_probs.values
    return false unless values.all? { |v| v.is_a?(Numeric) && v.finite? && v >= 0.0 && v <= 1.0 }

    total = values.sum(&:to_f)
    (total - 1.0).abs <= PROBABILITY_SUM_TOLERANCE
  end

  def default_http_request(uri, headers, body, timeout)
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = (uri.scheme == "https")
    http.open_timeout = timeout
    http.read_timeout = timeout

    request = Net::HTTP::Post.new(uri.request_uri, headers)
    request.body = body

    res = http.request(request)
    { code: res.code.to_i, body: res.body }
  end
end

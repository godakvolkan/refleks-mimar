# frozen_string_literal: true

require "json"
require "net/http"
require "uri"

class DecisionClient
  PROVIDERS = {
    jev: {
      url: "https://api.typesafe.ai/v1/systemone",
      model: "jev-latest",
      label: "TypeSafe Jev"
    }.freeze,
    cohere: {
      url: "https://api.cohere.com/v2/rerank",
      model: "rerank-v3.5",
      label: "Cohere Rerank"
    }.freeze,
    gemini: {
      url: "https://generativelanguage.googleapis.com/v1beta/decisions",
      model: "gemini-decision-1",
      label: "Gemini Decision"
    }.freeze
  }.freeze

  DEFAULT_API_URL = PROVIDERS.fetch(:jev).fetch(:url)
  DEFAULT_MODEL = PROVIDERS.fetch(:jev).fetch(:model)
  DEFAULT_TIMEOUT = 5
  DEFAULT_MAX_RETRIES = 2
  DEFAULT_RETRY_WAIT = 1.0
  RETRYABLE_STATUS = 429
  PROBABILITY_SUM_TOLERANCE = 0.02
  QUESTION_KEY = :decision

  class MissingApiKeyError < KeyError; end

  Result = Data.define(:ok, :probabilities, :latency_ms, :error) do
    def ok?
      ok
    end
  end

  attr_reader :provider, :model

  def self.from_env(env: ENV, **kwargs)
    if (key = non_empty(env, "JEV_API_KEY"))
      new(
        provider: :jev,
        api_key: key,
        api_url: env.fetch("JEV_API_URL", PROVIDERS.fetch(:jev).fetch(:url)),
        model: env.fetch("JEV_MODEL", PROVIDERS.fetch(:jev).fetch(:model)),
        **kwargs
      )
    elsif (key = non_empty(env, "COHERE_API_KEY"))
      new(
        provider: :cohere,
        api_key: key,
        api_url: env.fetch("COHERE_API_URL", PROVIDERS.fetch(:cohere).fetch(:url)),
        model: env.fetch("COHERE_MODEL", PROVIDERS.fetch(:cohere).fetch(:model)),
        **kwargs
      )
    elsif (key = non_empty(env, "GEMINI_API_KEY"))
      new(
        provider: :gemini,
        api_key: key,
        api_url: env.fetch("GEMINI_API_URL", PROVIDERS.fetch(:gemini).fetch(:url)),
        model: env.fetch("GEMINI_MODEL", PROVIDERS.fetch(:gemini).fetch(:model)),
        **kwargs
      )
    else
      raise MissingApiKeyError, missing_key_message
    end
  end

  def self.non_empty(env, key)
    value = env.fetch(key, nil).to_s.strip
    value.empty? ? nil : value
  end
  private_class_method :non_empty

  def self.missing_key_message
    <<~MSG.chomp
      API anahtarı tanımlı değil (JEV_API_KEY, COHERE_API_KEY veya GEMINI_API_KEY).
      Kurulum (örnek):
        PowerShell: $env:COHERE_API_KEY="anahtariniz"   # veya $env:JEV_API_KEY="..."
        Bash/Zsh:   export COHERE_API_KEY="anahtariniz" # veya export JEV_API_KEY="..."
      Örnek değişken şablonu için .env.example dosyasına bakabilirsiniz.
    MSG
  end

  def initialize(
    api_key:,
    provider: :jev,
    api_url: nil,
    model: nil,
    timeout: DEFAULT_TIMEOUT,
    http_requester: nil,
    clock: nil,
    rng: Random.new,
    max_retries: DEFAULT_MAX_RETRIES,
    retry_wait: DEFAULT_RETRY_WAIT,
    sleeper: nil
  )
    defaults = PROVIDERS.fetch(provider)
    @provider = provider
    @api_key = api_key
    @uri = URI.parse(api_url || defaults.fetch(:url))
    @model = model || defaults.fetch(:model)
    @timeout = timeout
    @http_requester = http_requester || method(:default_http_request)
    @clock = clock || -> { Process.clock_gettime(Process::CLOCK_MONOTONIC, :millisecond) }
    @rng = rng
    @max_retries = max_retries
    @retry_wait = retry_wait
    @sleeper = sleeper || ->(seconds) { sleep(seconds) }
  end

  def provider_label
    PROVIDERS.fetch(@provider).fetch(:label)
  end

  def decide(question:, options:, context:)
    shuffled_options = options.shuffle(random: @rng)
    payload = build_payload(question: question, options: shuffled_options, context: context)
    expected_ids = options.map(&:id)
    body = JSON.generate(payload)

    attempt = 0
    loop do
      started_at = @clock.call
      begin
        response = @http_requester.call(@uri, request_headers, body, @timeout)
      rescue Net::OpenTimeout, Net::ReadTimeout, Timeout::Error, SocketError,
             Errno::ECONNREFUSED, Errno::ECONNRESET, Errno::EHOSTUNREACH, OpenSSL::SSL::SSLError
        latency_ms = [(@clock.call - started_at).round, 0].max
        return Result.new(ok: false, probabilities: nil, latency_ms: latency_ms, error: "model yanıtı alınamadı")
      end

      latency_ms = [(@clock.call - started_at).round, 0].max
      code = response.fetch(:code).to_i

      if code == RETRYABLE_STATUS && attempt < @max_retries
        attempt += 1
        @sleeper.call(retry_delay(response, attempt))
        next
      end

      return parse_and_validate(response, shuffled_options, expected_ids, latency_ms)
    end
  end

  private

  # 429 (hız limiti) için bekleme süresi: sunucu Retry-After verdiyse ona uy,
  # yoksa deneme sayısına göre doğrusal geri çekilme uygula.
  def retry_delay(response, attempt)
    retry_after = response.is_a?(Hash) ? response[:retry_after] : nil
    if retry_after
      seconds = retry_after.to_f
      return seconds if seconds.positive?
    end
    @retry_wait * attempt
  end

  def request_headers
    base = {
      "Content-Type" => "application/json",
      "Accept" => "application/json"
    }

    case @provider
    when :gemini
      base.merge("x-goog-api-key" => @api_key)
    else
      base.merge("Authorization" => "Bearer #{@api_key}")
    end
  end

  def build_payload(question:, options:, context:)
    case @provider
    when :cohere
      {
        model: @model,
        query: "#{question}\n#{context}",
        documents: options.map { |opt| "#{opt.label} — #{opt.description}" }
      }
    when :gemini
      {
        model: @model,
        input: context.to_s,
        questions: {
          QUESTION_KEY => {
            type: "choice",
            instructions: question.to_s,
            criteria: build_criteria(options)
          }
        }
      }
    else
      {
        model: @model,
        state: context.to_s,
        questions: {
          QUESTION_KEY => {
            type: "choice",
            instructions: question.to_s,
            criteria: build_criteria(options)
          }
        }
      }
    end
  end

  def build_criteria(options)
    options.each_with_object({}) do |opt, acc|
      acc[opt.id] = "#{opt.label} — #{opt.description}"
    end
  end

  def parse_and_validate(response, shuffled_options, expected_ids, latency_ms)
    code = response.fetch(:code).to_i
    unless code.between?(200, 299)
      return Result.new(ok: false, probabilities: nil, latency_ms: latency_ms, error: "doğrulanamadı (HTTP #{code})")
    end

    parsed = JSON.parse(response.fetch(:body).to_s, symbolize_names: true)
    raw_probs = extract_probabilities(parsed, shuffled_options)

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

  def extract_probabilities(parsed, shuffled_options)
    case @provider
    when :cohere
      extract_cohere_probabilities(parsed, shuffled_options)
    else
      parsed.dig(:answers, QUESTION_KEY, :probabilities)
    end
  end

  def extract_cohere_probabilities(parsed, shuffled_options)
    results = parsed.fetch(:results)
    return nil unless results.is_a?(Array) && results.size == shuffled_options.size

    raw_scores = {}
    results.each do |item|
      return nil unless item.is_a?(Hash)

      idx = item.fetch(:index)
      score = item.fetch(:relevance_score)
      return nil unless idx.is_a?(Integer) && idx >= 0 && idx < shuffled_options.size
      return nil unless score.is_a?(Numeric) && score.finite? && score >= 0.0 && score <= 1.0

      id = shuffled_options.fetch(idx).id
      return nil if raw_scores.key?(id)

      raw_scores[id] = score.to_f
    end

    total = raw_scores.values.sum
    return nil unless total > 0.0

    raw_scores.transform_values { |score| score / total }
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
    { code: res.code.to_i, body: res.body, retry_after: res["retry-after"] }
  end
end

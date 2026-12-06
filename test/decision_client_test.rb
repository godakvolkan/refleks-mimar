# frozen_string_literal: true

require "minitest/autorun"
require "decision_client"
require "triz_matrix"

class DecisionClientTest < Minitest::Test
  def setup
    @options = TrizMatrix.solution_options(:fraud_detection, :false_declines)
  end

  def build_clock(times)
    ticks = times.dup
    -> { ticks.shift || times.last }
  end

  def test_valid_response_maps_probabilities_by_id_with_shuffled_order_and_measures_ms
    captured_keys = nil
    requester = lambda do |_uri, headers, body, timeout|
      assert_equal "Bearer test-secret", headers.fetch("Authorization")
      assert_equal 5, timeout
      parsed_req = JSON.parse(body, symbolize_names: true)
      captured_keys = parsed_req.dig(:questions, :decision, :criteria).keys

      {
        code: 200,
        body: JSON.generate(
          model: "jev-latest",
          answers: {
            decision: {
              type: "choice",
              choice: "risk_based_step_up",
              probabilities: {
                gray_zone_review: 0.15,
                none: 0.01,
                risk_based_step_up: 0.80,
                segment_based_threshold: 0.04
              }
            }
          }
        )
      }
    end

    client = DecisionClient.new(
      api_key: "test-secret",
      http_requester: requester,
      clock: build_clock([1000, 1142]),
      rng: Random.new(42)
    )

    result = client.decide(
      question: "En uygun çözümü seç",
      options: @options,
      context: "Herkese ek doğrulama yapıyoruz."
    )

    assert result.ok?
    assert_equal 142, result.latency_ms
    assert_nil result.error
    assert_equal 0.80, result.probabilities.fetch(:risk_based_step_up)
    assert_equal 0.15, result.probabilities.fetch(:gray_zone_review)
    assert_equal @options.map(&:id).sort, captured_keys.sort
  end

  def test_cohere_rerank_maps_shuffled_indices_and_normalizes_probabilities
    requester = lambda do |uri, headers, body, _timeout|
      assert_equal "/v2/rerank", uri.path
      assert_equal "Bearer cohere-secret", headers.fetch("Authorization")
      parsed_req = JSON.parse(body, symbolize_names: true)
      docs = parsed_req.fetch(:documents)
      assert_equal @options.size, docs.size

      results = docs.each_with_index.map do |doc, idx|
        score = doc.include?("Risk bazlı") ? 0.60 : 0.10
        { index: idx, relevance_score: score }
      end

      { code: 200, body: JSON.generate(results: results) }
    end

    client = DecisionClient.new(
      provider: :cohere,
      api_key: "cohere-secret",
      http_requester: requester,
      clock: build_clock([200, 480]),
      rng: Random.new(7)
    )

    result = client.decide(question: "Çözüm seç", options: @options, context: "Bağlam")

    assert result.ok?
    assert_equal 280, result.latency_ms
    assert_in_delta 1.0, result.probabilities.values.sum, 0.001
    top_id, = result.probabilities.max_by { |_id, prob| prob }
    assert_equal :risk_based_step_up, top_id
  end

  def test_cohere_missing_result_index_returns_unverified
    requester = lambda do |_uri, _headers, _body, _timeout|
      { code: 200, body: JSON.generate(results: [{ index: 0, relevance_score: 0.9 }]) }
    end

    client = DecisionClient.new(provider: :cohere, api_key: "k", http_requester: requester, clock: build_clock([0, 40]))
    result = client.decide(question: "Soru", options: @options, context: "Bağlam")

    refute result.ok?
    assert_equal "doğrulanamadı", result.error
  end

  def test_missing_id_returns_unverified
    requester = lambda do |_uri, _headers, _body, _timeout|
      {
        code: 200,
        body: JSON.generate(
          answers: {
            decision: {
              probabilities: {
                risk_based_step_up: 0.85,
                gray_zone_review: 0.15
              }
            }
          }
        )
      }
    end

    client = DecisionClient.new(api_key: "k", http_requester: requester, clock: build_clock([0, 50]))
    result = client.decide(question: "Soru", options: @options, context: "Bağlam")

    refute result.ok?
    assert_equal "doğrulanamadı", result.error
    assert_nil result.probabilities
  end

  def test_extra_id_returns_unverified
    requester = lambda do |_uri, _headers, _body, _timeout|
      {
        code: 200,
        body: JSON.generate(
          answers: {
            decision: {
              probabilities: {
                risk_based_step_up: 0.70,
                gray_zone_review: 0.10,
                segment_based_threshold: 0.10,
                none: 0.05,
                unexpected_extra: 0.05
              }
            }
          }
        )
      }
    end

    client = DecisionClient.new(api_key: "k", http_requester: requester, clock: build_clock([0, 50]))
    result = client.decide(question: "Soru", options: @options, context: "Bağlam")

    refute result.ok?
    assert_equal "doğrulanamadı", result.error
  end

  def test_probability_sum_out_of_tolerance_returns_unverified
    requester = lambda do |_uri, _headers, _body, _timeout|
      {
        code: 200,
        body: JSON.generate(
          answers: {
            decision: {
              probabilities: {
                risk_based_step_up: 0.60,
                gray_zone_review: 0.10,
                segment_based_threshold: 0.10,
                none: 0.05
              }
            }
          }
        )
      }
    end

    client = DecisionClient.new(api_key: "k", http_requester: requester, clock: build_clock([0, 50]))
    result = client.decide(question: "Soru", options: @options, context: "Bağlam")

    refute result.ok?
    assert_equal "doğrulanamadı", result.error
  end

  def test_malformed_json_returns_unverified
    requester = ->(_uri, _headers, _body, _timeout) { { code: 200, body: "{not-json" } }
    client = DecisionClient.new(api_key: "k", http_requester: requester, clock: build_clock([10, 75]))
    result = client.decide(question: "Soru", options: @options, context: "Bağlam")

    refute result.ok?
    assert_equal "doğrulanamadı", result.error
    assert_equal 65, result.latency_ms
  end

  def test_http_500_returns_unverified_with_status_code
    requester = ->(_uri, _headers, _body, _timeout) { { code: 500, body: '{"error":"boom"}' } }
    client = DecisionClient.new(api_key: "k", http_requester: requester, clock: build_clock([100, 210]))
    result = client.decide(question: "Soru", options: @options, context: "Bağlam")

    refute result.ok?
    assert_equal "doğrulanamadı (HTTP 500)", result.error
    assert_equal 110, result.latency_ms
  end

  def test_http_429_is_retried_then_succeeds
    calls = 0
    slept = []
    requester = lambda do |_uri, _headers, _body, _timeout|
      calls += 1
      if calls < 3
        { code: 429, body: "rate limited", retry_after: nil }
      else
        {
          code: 200,
          body: JSON.generate(
            answers: {
              decision: {
                probabilities: {
                  risk_based_step_up: 0.80,
                  gray_zone_review: 0.15,
                  segment_based_threshold: 0.04,
                  none: 0.01
                }
              }
            }
          )
        }
      end
    end

    client = DecisionClient.new(
      api_key: "k",
      http_requester: requester,
      clock: build_clock([0, 50, 50, 90, 90, 140]),
      sleeper: ->(seconds) { slept << seconds }
    )
    result = client.decide(question: "Soru", options: @options, context: "Bağlam")

    assert result.ok?, "429 sonrası yeniden deneme başarılı olmalı"
    assert_equal 3, calls, "iki kez 429 alıp üçüncüde başarılı olmalı"
    assert_equal [1.0, 2.0], slept, "doğrusal geri çekilme (1s, 2s) uygulanmalı"
  end

  def test_http_429_gives_up_after_max_retries_without_blocking
    slept = []
    requester = ->(_uri, _headers, _body, _timeout) { { code: 429, body: "rate limited" } }
    client = DecisionClient.new(
      api_key: "k",
      http_requester: requester,
      clock: build_clock([0, 10]),
      max_retries: 2,
      sleeper: ->(seconds) { slept << seconds }
    )
    result = client.decide(question: "Soru", options: @options, context: "Bağlam")

    refute result.ok?
    assert_equal "doğrulanamadı (HTTP 429)", result.error
    assert_equal 2, slept.size, "en fazla 2 yeniden deneme bekledi"
  end

  def test_http_429_respects_retry_after_header
    slept = []
    calls = 0
    requester = lambda do |_uri, _headers, _body, _timeout|
      calls += 1
      calls == 1 ? { code: 429, body: "slow down", retry_after: "4" } : { code: 500, body: "x" }
    end
    client = DecisionClient.new(
      api_key: "k",
      http_requester: requester,
      clock: build_clock([0, 10, 10, 20]),
      sleeper: ->(seconds) { slept << seconds }
    )
    client.decide(question: "Soru", options: @options, context: "Bağlam")

    assert_equal [4.0], slept, "Retry-After başlığındaki saniyeye uyulmalı"
  end

  def test_timeout_returns_unavailable_error
    requester = ->(_uri, _headers, _body, _timeout) { raise Net::ReadTimeout }
    client = DecisionClient.new(api_key: "k", http_requester: requester, clock: build_clock([0, 5002]))
    result = client.decide(question: "Soru", options: @options, context: "Bağlam")

    refute result.ok?
    assert_equal "model yanıtı alınamadı", result.error
    assert_equal 5002, result.latency_ms
  end

  def test_from_env_selects_cohere_and_raises_when_unset
    cohere_client = DecisionClient.from_env(env: { "COHERE_API_KEY" => "abc" })
    assert_equal :cohere, cohere_client.provider

    err = assert_raises(DecisionClient::MissingApiKeyError) do
      DecisionClient.from_env(env: {})
    end
    assert_includes err.message, "COHERE_API_KEY"
    assert_includes err.message, "JEV_API_KEY"
  end
end

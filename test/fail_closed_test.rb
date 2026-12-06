# frozen_string_literal: true

require "minitest/autorun"
require "stringio"
require "cli"

class FailClosedTest < Minitest::Test
  FakeClient = Struct.new(:responses) do
    def decide(question:, options:, context:)
      responses.shift || DecisionClient::Result.new(ok: false, probabilities: nil, latency_ms: 0, error: "doğrulanamadı")
    end
  end

  def test_player_selecting_other_is_not_scored_and_triggers_scope_warning
    decision = DecisionClient::Result.new(
      ok: true,
      probabilities: {
        fraud_detection: 0.70,
        payment_latency: 0.10,
        duplicate_prevention: 0.05,
        transaction_throughput: 0.05,
        auditability: 0.05,
        other: 0.05
      },
      latency_ms: 110,
      error: nil
    )

    entry = Scorecard.evaluate_step(
      step_name: "Problem",
      user_option: TrizMatrix::OTHER_OPTION,
      options: TrizMatrix.goal_options,
      decision: decision
    )

    assert_equal :out_of_scope, entry.status
    assert_nil entry.penalty
    refute entry.both_other
  end

  def test_model_selecting_none_is_not_scored
    options = TrizMatrix.solution_options(:fraud_detection, :false_declines)
    user_opt = TrizMatrix.find_option(options, :risk_based_step_up)

    decision = DecisionClient::Result.new(
      ok: true,
      probabilities: {
        risk_based_step_up: 0.15,
        gray_zone_review: 0.10,
        segment_based_threshold: 0.05,
        none: 0.70
      },
      latency_ms: 98,
      error: nil
    )

    entry = Scorecard.evaluate_step(
      step_name: "Çözüm",
      user_option: user_opt,
      options: options,
      decision: decision
    )

    assert_equal :out_of_scope, entry.status
    assert_nil entry.penalty
  end

  def test_cli_out_of_scope_scenario_warns_offers_recovery_and_awards_kapsam_bekcisi
    model_other = DecisionClient::Result.new(
      ok: true,
      probabilities: {
        fraud_detection: 0.02,
        payment_latency: 0.02,
        duplicate_prevention: 0.02,
        transaction_throughput: 0.02,
        auditability: 0.02,
        other: 0.90
      },
      latency_ms: 95,
      error: nil
    )

    # 3: hazır senaryo 3 (ödeme dışı) -> 6: other -> 3: turu bitir -> h: yeni tura geçme
    input = StringIO.new("3\n6\n3\nh\n")
    output = StringIO.new
    client = FakeClient.new([model_other])

    cli = CLI.new(client: client, input: input, output: output, env: { "NO_COLOR" => "1" }, tty: false)
    assert cli.run

    text = output.string
    assert_includes text, "[Kapsam uyarısı]"
    assert_includes text, "1) Niyeti yeniden yaz"
    assert_includes text, "2) Aynı adımı tekrarla"
    assert_includes text, "3) Turu bitir"
    assert_includes text, "kapsam dışı"
    assert_includes text, "Modelle uyum: Puanlanmadı"
    assert_includes text, "Kapsam bekçisi"
  end

  def test_cli_handles_missing_api_key_gracefully
    input = StringIO.new
    output = StringIO.new
    cli = CLI.new(client: nil, input: input, output: output, env: {}, tty: false)

    refute cli.run
    assert_includes output.string, "JEV_API_KEY"
  end
end

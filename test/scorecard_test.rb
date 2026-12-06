# frozen_string_literal: true

require "minitest/autorun"
require "scorecard"

class ScorecardTest < Minitest::Test
  FakeDecision = Data.define(:ok, :probabilities, :latency_ms, :error) do
    def ok?
      ok
    end
  end

  def test_penalty_calculation_80_vs_15_is_65_and_top_pick_is_0
    options = TrizMatrix.solution_options(:fraud_detection, :false_declines)
    top_opt = TrizMatrix.find_option(options, :risk_based_step_up)
    second_opt = TrizMatrix.find_option(options, :gray_zone_review)

    decision = FakeDecision.new(
      ok: true,
      probabilities: {
        risk_based_step_up: 0.80,
        gray_zone_review: 0.15,
        segment_based_threshold: 0.04,
        none: 0.01
      },
      latency_ms: 142,
      error: nil
    )

    entry_second = Scorecard.evaluate_step(
      step_name: "Çözüm",
      user_option: second_opt,
      options: options,
      decision: decision
    )
    assert_equal :scored, entry_second.status
    assert_equal 65, entry_second.penalty
    refute entry_second.user_matched_top

    entry_top = Scorecard.evaluate_step(
      step_name: "Çözüm",
      user_option: top_opt,
      options: options,
      decision: decision
    )
    assert_equal :scored, entry_top.status
    assert_equal 0, entry_top.penalty
    assert entry_top.user_matched_top
  end

  def test_unscored_rows_are_excluded_from_round_average
    goals = TrizMatrix.goal_options
    goal_opt = TrizMatrix.find_option(goals, :fraud_detection)

    ok_decision = FakeDecision.new(
      ok: true,
      probabilities: {
        fraud_detection: 0.80,
        payment_latency: 0.05,
        duplicate_prevention: 0.05,
        transaction_throughput: 0.05,
        auditability: 0.03,
        other: 0.02
      },
      latency_ms: 120,
      error: nil
    )
    failed_decision = FakeDecision.new(ok: false, probabilities: nil, latency_ms: 5000, error: "model yanıtı alınamadı")

    e1 = Scorecard.evaluate_step(step_name: "Problem", user_option: goal_opt, options: goals, decision: ok_decision)
    e2 = Scorecard.evaluate_step(step_name: "Çelişki", user_option: goal_opt, options: goals, decision: failed_decision)

    round = Scorecard.evaluate_round(round_number: 1, scenario_title: "Test", entries: [e1, e2])
    assert_equal 0, round.average_penalty
    assert_equal 100, round.alignment
    # Doğrulanamayan satır ortalamaya girmez; ancak tur kısmi olarak işaretlenir
    # ve seviye yanıltıcı olmasın diye "(kısmi)" etiketiyle gösterilir.
    assert round.partial
    assert_equal 1, round.scored_count
    assert_equal 2, round.attempted_count
    assert_equal "Refleks Mimar (kısmi)", round.level
  end

  def test_level_thresholds
    assert_equal "Refleks Mimar", Scorecard.level_for(85)
    assert_equal "Dengeli Mühendis", Scorecard.level_for(84)
    assert_equal "Dengeli Mühendis", Scorecard.level_for(60)
    assert_equal "Çelişki Çırağı", Scorecard.level_for(59)
    assert_equal "Puanlanmadı", Scorecard.level_for(nil)
  end

  def test_badges_tam_uyum_seri_and_kapsam_bekcisi
    opt = TrizMatrix.find_option(TrizMatrix.goal_options, :fraud_detection)
    top_entry = Scorecard::StepEntry.new(
      step_name: "Problem",
      user_option: opt,
      top_two: [{ id: :fraud_detection, label: "Dolandırıcılık yakalama", probability: 0.9 }],
      latency_ms: 100,
      status: :scored,
      penalty: 0,
      reason: nil,
      user_matched_top: true,
      both_other: false
    )

    round1 = Scorecard.evaluate_round(
      round_number: 1,
      scenario_title: "Senaryo 1",
      entries: [top_entry, top_entry, top_entry]
    )
    assert_includes round1.badges, "Tam uyum"
    refute_includes round1.badges, "Seri"

    round2 = Scorecard.evaluate_round(
      round_number: 2,
      scenario_title: "Senaryo 2",
      entries: [top_entry, top_entry, top_entry],
      previous_alignment: round1.alignment
    )
    assert_includes round2.badges, "Tam uyum"
    assert_includes round2.badges, "Seri"

    other_entry = Scorecard::StepEntry.new(
      step_name: "Problem",
      user_option: TrizMatrix::OTHER_OPTION,
      top_two: [{ id: :other, label: "Diğer (kapsam dışı)", probability: 0.95 }],
      latency_ms: 95,
      status: :out_of_scope,
      penalty: nil,
      reason: "kapsam dışı (ortak karar)",
      user_matched_top: false,
      both_other: true
    )

    round3 = Scorecard.evaluate_round(
      round_number: 3,
      scenario_title: "Senaryo 3",
      entries: [other_entry]
    )
    assert_nil round3.alignment
    assert_includes round3.badges, "Kapsam bekçisi"
  end

  def test_no_color_disables_ansi_escape_codes
    opt = TrizMatrix.find_option(TrizMatrix.goal_options, :fraud_detection)
    entry = Scorecard::StepEntry.new(
      step_name: "Problem",
      user_option: opt,
      top_two: [{ id: :fraud_detection, label: "Dolandırıcılık yakalama", probability: 0.72 }],
      latency_ms: 138,
      status: :scored,
      penalty: 0,
      reason: nil,
      user_matched_top: true,
      both_other: false
    )
    round = Scorecard.evaluate_round(round_number: 1, scenario_title: "Herkese ek doğrulama", entries: [entry])

    colored = Scorecard.format_round(round, env: {}, tty: true)
    assert_includes colored, "\e["

    plain_no_color = Scorecard.format_round(round, env: { "NO_COLOR" => "1" }, tty: true)
    refute_includes plain_no_color, "\e["

    plain_non_tty = Scorecard.format_round(round, env: {}, tty: false)
    refute_includes plain_non_tty, "\e["
  end
end

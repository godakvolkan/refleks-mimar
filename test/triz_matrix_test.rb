# frozen_string_literal: true

require "minitest/autorun"
require "triz_matrix"

class TrizMatrixTest < Minitest::Test
  def test_all_15_pairs_exist_and_have_at_least_two_solutions
    assert_equal 5, TrizMatrix::GOALS.size
    assert_equal 15, TrizMatrix::PAIRS.size
    assert TrizMatrix::PAIRS.frozen?

    TrizMatrix::GOALS.each do |goal|
      effects = TrizMatrix::EFFECTS_BY_GOAL.fetch(goal.id)
      assert_equal 3, effects.size

      effects.each do |effect|
        solutions = TrizMatrix::PAIRS.fetch([goal.id, effect.id])
        assert_operator solutions.size, :>=, 2, "#{goal.id} + #{effect.id} en az 2 çözüm içermeli"
      end
    end
  end

  def test_menus_include_fail_closed_options
    assert_equal :other, TrizMatrix.goal_options.last.id

    TrizMatrix::GOALS.each do |goal|
      effect_menu = TrizMatrix.effect_options(goal.id)
      assert_equal :other, effect_menu.last.id

      TrizMatrix::EFFECTS_BY_GOAL.fetch(goal.id).each do |effect|
        solution_menu = TrizMatrix.solution_options(goal.id, effect.id)
        assert_equal :none, solution_menu.last.id
      end
    end
  end

  def test_unknown_pair_raises_key_error
    assert_raises(KeyError) do
      TrizMatrix.solution_options(:fraud_detection, :nonexistent_effect)
    end

    assert_raises(KeyError) do
      TrizMatrix.effect_options(:unknown_goal)
    end
  end

  def test_all_option_ids_are_globally_unique
    goal_ids = TrizMatrix::GOALS.map(&:id)
    effect_ids = TrizMatrix::EFFECTS_BY_GOAL.values.flatten.map(&:id)
    solution_ids = TrizMatrix::PAIRS.values.flatten.map(&:id)
    all_ids = goal_ids + effect_ids + solution_ids + [:other, :none]

    assert_equal all_ids.uniq.size, all_ids.size, "Tekrarlayan seçenek kimliği bulundu"
  end
end

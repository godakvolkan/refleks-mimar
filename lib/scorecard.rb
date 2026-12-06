# frozen_string_literal: true

require_relative "triz_matrix"

module Scorecard
  ANSI = {
    green: "\e[32m",
    yellow: "\e[33m",
    red: "\e[31m",
    gray: "\e[90m",
    bold: "\e[1m",
    reset: "\e[0m"
  }.freeze

  StepEntry = Data.define(
    :step_name,
    :user_option,
    :top_two,
    :latency_ms,
    :status,
    :penalty,
    :reason,
    :user_matched_top,
    :both_other
  )

  RoundResult = Data.define(
    :round_number,
    :scenario_title,
    :entries,
    :alignment,
    :average_penalty,
    :average_latency_ms,
    :level,
    :badges,
    :scored_count,
    :attempted_count,
    :partial
  )

  def self.color_enabled?(env: ENV, tty: $stdout.tty?)
    return false if env.key?("NO_COLOR")

    Boolean(tty)
  end

  def self.Boolean(value)
    !!value
  end
  private_class_method :Boolean

  def self.colorize(text, color_key, enabled:)
    return text unless enabled

    "#{ANSI.fetch(color_key)}#{text}#{ANSI.fetch(:reset)}"
  end

  def self.penalty_color(entry)
    return :gray unless entry.status == :scored

    case entry.penalty
    when 0..10 then :green
    when 11..40 then :yellow
    else :red
    end
  end

  def self.calculate_penalty(top_probability, user_probability)
    ((top_probability - user_probability) * 100).round
  end

  def self.level_for(alignment, partial: false)
    return "Puanlanmadı" if alignment.nil?

    base = if alignment >= 85
             "Refleks Mimar"
           elsif alignment >= 60
             "Dengeli Mühendis"
           else
             "Çelişki Çırağı"
           end

    partial ? "#{base} (kısmi)" : base
  end

  def self.evaluate_step(step_name:, user_option:, options:, decision:)
    latency_ms = decision&.latency_ms

    if decision.nil? || !decision.ok?
      return StepEntry.new(
        step_name: step_name,
        user_option: user_option,
        top_two: [],
        latency_ms: latency_ms,
        status: :unverified,
        penalty: nil,
        reason: decision&.error || "doğrulanamadı",
        user_matched_top: false,
        both_other: false
      )
    end

    ranked = decision.probabilities
      .sort_by { |id, prob| [-prob, id.to_s] }
    top_id, top_prob = ranked.first
    top_two = ranked.first(2).map do |id, prob|
      option = TrizMatrix.find_option(options, id)
      { id: id, label: option.short_label, probability: prob }
    end

    user_fail_closed = TrizMatrix.fail_closed_id?(user_option.id)
    model_fail_closed = TrizMatrix.fail_closed_id?(top_id)
    both_other = user_option.id == :other && top_id == :other

    if user_fail_closed || model_fail_closed
      reason = if both_other
                 "kapsam dışı (ortak karar)"
               elsif user_fail_closed
                 "kapsam dışı (oyuncu)"
               else
                 "kapsam dışı (model)"
               end

      return StepEntry.new(
        step_name: step_name,
        user_option: user_option,
        top_two: top_two,
        latency_ms: latency_ms,
        status: :out_of_scope,
        penalty: nil,
        reason: reason,
        user_matched_top: false,
        both_other: both_other
      )
    end

    user_prob = decision.probabilities.fetch(user_option.id)
    penalty = user_option.id == top_id ? 0 : calculate_penalty(top_prob, user_prob)

    StepEntry.new(
      step_name: step_name,
      user_option: user_option,
      top_two: top_two,
      latency_ms: latency_ms,
      status: :scored,
      penalty: penalty,
      reason: nil,
      user_matched_top: user_option.id == top_id,
      both_other: false
    )
  end

  def self.evaluate_round(round_number:, scenario_title:, entries:, previous_alignment: nil)
    scored = entries.select { |entry| entry.status == :scored }
    latencies = entries.map(&:latency_ms).compact

    average_penalty = if scored.empty?
                        nil
                      else
                        (scored.sum(&:penalty).to_f / scored.size).round
                      end

    alignment = average_penalty.nil? ? nil : [100 - average_penalty, 0].max
    average_latency_ms = latencies.empty? ? nil : (latencies.sum.to_f / latencies.size).round

    scored_count = scored.size
    attempted_count = entries.size
    partial = !alignment.nil? && scored_count < attempted_count

    badges = []
    if scored.size == 3 && scored.all?(&:user_matched_top)
      badges << "Tam uyum"
    end
    if entries.any?(&:both_other)
      badges << "Kapsam bekçisi"
    end
    if !alignment.nil? && !previous_alignment.nil? && alignment >= 85 && previous_alignment >= 85
      badges << "Seri"
    end

    RoundResult.new(
      round_number: round_number,
      scenario_title: scenario_title,
      entries: entries,
      alignment: alignment,
      average_penalty: average_penalty,
      average_latency_ms: average_latency_ms,
      level: level_for(alignment, partial: partial),
      badges: badges.freeze,
      scored_count: scored_count,
      attempted_count: attempted_count,
      partial: partial
    )
  end

  def self.format_round(round_result, env: ENV, tty: $stdout.tty?, model_label: "Model")
    use_color = color_enabled?(env: env, tty: tty)
    lines = []
    header = "TUR #{round_result.round_number} · Senaryo: #{round_result.scenario_title}"
    lines << colorize(header, :bold, enabled: use_color)
    lines << format("%-10s %-24s %-38s %-8s %s", "Adım", "Sen", "#{model_label} ilk iki aday", "API", "Ceza")

    round_result.entries.each do |entry|
      jev_text = format_top_two(entry)
      api_text = entry.latency_ms.nil? ? "-" : "#{entry.latency_ms} ms"
      penalty_text = case entry.status
                     when :scored then entry.penalty.to_s
                     when :unverified then "doğrulanamadı"
                     when :out_of_scope then "kapsam dışı"
                     end

      row = format(
        "%-10s %-24s %-38s %-8s %s",
        truncate(entry.step_name, 10),
        truncate(entry.user_option.short_label, 24),
        truncate(jev_text, 38),
        api_text,
        penalty_text
      )
      lines << colorize(row, penalty_color(entry), enabled: use_color)
    end

    lines << ("-" * 85)

    alignment_text = round_result.alignment.nil? ? "Puanlanmadı" : "#{round_result.alignment}/100"
    avg_api_text = round_result.average_latency_ms.nil? ? "-" : "#{round_result.average_latency_ms} ms"
    lines << "Modelle uyum: #{alignment_text} · Seviye: #{round_result.level} · Ortalama API: #{avg_api_text}"

    if round_result.partial
      warning = "⚠ Kısmi tur: #{round_result.attempted_count} adımdan yalnızca #{round_result.scored_count}'i puanlandı; kalanlar doğrulanamadı. Uyum yalnızca puanlanan adımların ortalamasıdır."
      lines << colorize(warning, :yellow, enabled: use_color)
    end

    unless round_result.badges.empty?
      lines << "Rozetler: #{round_result.badges.join(', ')}"
    end

    if round_result.average_latency_ms
      lines << "Hız notu: #{model_label} ortalama #{round_result.average_latency_ms} ms (canlı ölçüm, menü okunurken arka planda). Üretken LLM: 5–11 sn (ders referansı)."
    else
      lines << "Hız notu: Canlı API ölçümü alınamadı. Üretken LLM: 5–11 sn (ders referansı)."
    end

    lines.join("\n")
  end

  def self.format_summary(round_results, env: ENV, tty: $stdout.tty?)
    use_color = color_enabled?(env: env, tty: tty)
    lines = []
    lines << colorize("TURLAR ÖZETİ", :bold, enabled: use_color)
    lines << format("%-5s %-28s %-12s %-18s %s", "Tur", "Senaryo", "Uyum", "Seviye", "Rozetler")
    lines << ("-" * 85)

    round_results.each do |res|
      alignment_text = res.alignment.nil? ? "Puanlanmadı" : "#{res.alignment}/100"
      badges_text = res.badges.empty? ? "-" : res.badges.join(", ")
      lines << format(
        "%-5s %-28s %-12s %-18s %s",
        res.round_number.to_s,
        truncate(res.scenario_title, 28),
        alignment_text,
        res.level,
        badges_text
      )
    end

    lines.join("\n")
  end

  def self.format_top_two(entry)
    if entry.status == :unverified
      entry.reason || "doğrulanamadı"
    elsif entry.top_two.empty?
      "-"
    else
      entry.top_two.map { |item| "%#{(item.fetch(:probability) * 100).round} #{item.fetch(:label)}" }.join(", ")
    end
  end
  private_class_method :format_top_two

  def self.truncate(text, max_len)
    str = text.to_s
    return str if str.length <= max_len

    "#{str[0, max_len - 1]}…"
  end
  private_class_method :truncate
end

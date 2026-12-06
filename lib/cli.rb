# frozen_string_literal: true

require_relative "decision_client"
require_relative "scenarios"
require_relative "scorecard"
require_relative "triz_matrix"

class CLI
  def initialize(client: nil, input: $stdin, output: $stdout, env: ENV, tty: nil)
    @client = client
    @input = input
    @output = output
    @env = env
    @tty = tty.nil? ? output.respond_to?(:tty?) && output.tty? : tty
  end

  def run
    @client ||= DecisionClient.from_env(env: @env)
    print_banner

    rounds = []
    round_number = 1

    loop do
      previous_alignment = rounds.last&.alignment
      round_result = play_round(round_number, previous_alignment)
      break if round_result.nil?

      rounds << round_result
      @output.puts
      model_label = @client.respond_to?(:provider_label) ? @client.provider_label : "Model"
      @output.puts Scorecard.format_round(round_result, env: @env, tty: @tty, model_label: model_label)
      @output.puts

      break unless ask_yes_no("Yeni tura geçmek ister misiniz? (e/h): ")

      round_number += 1
    end

    unless rounds.empty?
      @output.puts
      @output.puts Scorecard.format_summary(rounds, env: @env, tty: @tty)
    end

    true
  rescue DecisionClient::MissingApiKeyError => e
    @output.puts e.message
    false
  rescue Interrupt
    @output.puts "\nOyun sonlandırıldı."
    true
  end

  private

  def print_banner
    model_label = @client.respond_to?(:provider_label) ? @client.provider_label : "Karar Modeli"
    @output.puts "=== Anlık Ödeme Altyapısı · TRIZ Karar Oyunu ==="
    @output.puts "Mühendislik çelişkisini tanımla, çözümünü seç; #{model_label} arka planda değerlendirsin."
    @output.puts
  end

  def play_round(round_number, previous_alignment)
    loop do
      @output.puts "--- TUR #{round_number} ---"
      scenario_title, intent = prompt_intent
      return nil if intent.nil?

      outcome = execute_steps(intent)
      case outcome.fetch(:action)
      when :eof
        return nil
      when :rewrite_intent
        @output.puts
        next
      when :done
        return Scorecard.evaluate_round(
          round_number: round_number,
          scenario_title: scenario_title,
          entries: outcome.fetch(:entries),
          previous_alignment: previous_alignment
        )
      end
    end
  end

  def execute_steps(intent)
    entries = []

    # Adım 2: İyileştirilecek özellik (Problem)
    goal_outcome = run_decision_step(
      step_name: "Problem",
      prompt_title: "Adım 2 · İyileştirilecek özellik hangisi?",
      question: "İyileştirilmek istenen temel özellik hangisi?",
      options: TrizMatrix.goal_options,
      context: "Kullanıcı niyeti: #{intent}"
    )
    return handle_step_outcome(goal_outcome, entries) unless goal_outcome.fetch(:action) == :continue

    goal_entry = goal_outcome.fetch(:entry)
    goal_opt = goal_entry.user_option
    entries << goal_entry

    # Adım 3a: Olumsuz etki (Çelişki)
    effect_options = TrizMatrix.effect_options(goal_opt.id)
    effect_outcome = run_decision_step(
      step_name: "Çelişki",
      prompt_title: "Adım 3a · Bu iyileştirme hangi olumsuz etkiyi tetikliyor?",
      question: "Bu iyileştirmenin yol açtığı olumsuz etki (çelişki) hangisi?",
      options: effect_options,
      context: "Kullanıcı niyeti: #{intent}\nİyileştirilecek özellik: #{goal_opt.label}"
    )
    return handle_step_outcome(effect_outcome, entries) unless effect_outcome.fetch(:action) == :continue

    effect_entry = effect_outcome.fetch(:entry)
    effect_opt = effect_entry.user_option
    entries << effect_entry

    # Adım 3b: Çözüm adayı
    solution_options = TrizMatrix.solution_options(goal_opt.id, effect_opt.id)
    solution_outcome = run_decision_step(
      step_name: "Çözüm",
      prompt_title: "Adım 3b · Hangi TRIZ çözüm adayını seçersiniz?",
      question: "Bu çelişkiyi çözen en uygun TRIZ mühendislik çözümü hangisi?",
      options: solution_options,
      context: "Kullanıcı niyeti: #{intent}\nİyileştirilecek özellik: #{goal_opt.label}\nOlumsuz etki: #{effect_opt.label}"
    )
    return handle_step_outcome(solution_outcome, entries) unless solution_outcome.fetch(:action) == :continue

    entries << solution_outcome.fetch(:entry)
    { action: :done, entries: entries }
  rescue KeyError => e
    @output.puts "\n[Kapsam uyarısı] Desteklenmeyen hedef/etki çifti (#{e.message}). Puan üretilmedi."
    { action: :done, entries: entries }
  end

  def handle_step_outcome(outcome, entries)
    if outcome.fetch(:action) == :finish_round
      entries << outcome.fetch(:entry)
      { action: :done, entries: entries }
    else
      outcome
    end
  end

  def run_decision_step(step_name:, prompt_title:, question:, options:, context:)
    loop do
      decision_thread = Thread.new do
        @client.decide(question: question, options: options, context: context)
      end

      user_opt = prompt_option(prompt_title, options)
      if user_opt.nil?
        decision_thread.kill
        return { action: :eof }
      end

      decision = decision_thread.value
      entry = Scorecard.evaluate_step(
        step_name: step_name,
        user_option: user_opt,
        options: options,
        decision: decision
      )

      if entry.status == :out_of_scope
        recovery = prompt_fail_closed_recovery(entry)
        case recovery
        when :eof
          return { action: :eof }
        when :rewrite_intent
          return { action: :rewrite_intent }
        when :retry_step
          @output.puts
          next
        when :finish_round
          return { action: :finish_round, entry: entry }
        end
      end

      return { action: :continue, entry: entry }
    end
  end

  def prompt_intent
    loop do
      @output.puts "Adım 1 · Niyet (hazır senaryo seçin veya kendi probleminizi yazın):"
      Scenarios::ALL.each do |sc|
        @output.puts "  #{sc.id}) #{sc.title} — \"#{sc.intent}\""
      end
      @output.puts "  4) Kendi mühendislik problemimi yazacağım"

      choice = read_line("Seçiminiz (1-4): ")
      return [nil, nil] if choice.nil?

      case choice
      when "1", "2", "3"
        sc = Scenarios.fetch(choice.to_i - 1)
        @output.puts "Seçilen senaryo: #{sc.intent}\n\n"
        return [sc.title, sc.intent]
      when "4"
        text = prompt_custom_intent
        return [nil, nil] if text.nil?

        return ["Özel senaryo", text]
      else
        @output.puts "Geçersiz seçim. Lütfen 1 ile 4 arasında bir değer girin.\n\n"
      end
    end
  end

  def prompt_custom_intent
    loop do
      text = read_line("Mühendislik probleminizi yazın: ")
      return nil if text.nil?

      return text unless text.empty?

      @output.puts "Boş giriş kabul edilmez. Lütfen probleminizi kısaca tarif edin."
    end
  end

  def prompt_option(title, options)
    @output.puts title
    options.each_with_index do |opt, idx|
      @output.puts "  #{idx + 1}) #{opt.label}"
    end

    loop do
      raw = read_line("Seçiminiz (1-#{options.size}): ")
      return nil if raw.nil?

      if raw.match?(/\A\d+\z/)
        idx = raw.to_i - 1
        if idx >= 0 && idx < options.size
          @output.puts
          return options.fetch(idx)
        end
      end

      @output.puts "Geçersiz seçim. Lütfen 1 ile #{options.size} arasında bir sayı girin."
    end
  end

  def prompt_fail_closed_recovery(entry)
    @output.puts "[Kapsam uyarısı] #{entry.step_name} adımı kapsam dışı olarak işaretlendi (#{entry.reason}). Zorla puan üretilmedi."
    @output.puts "  1) Niyeti yeniden yaz"
    @output.puts "  2) Aynı adımı tekrarla"
    @output.puts "  3) Turu bitir"

    loop do
      raw = read_line("Seçiminiz (1-3): ")
      return :eof if raw.nil?

      case raw
      when "1" then return :rewrite_intent
      when "2" then return :retry_step
      when "3" then return :finish_round
      else
        @output.puts "Geçersiz seçim. Lütfen 1, 2 veya 3 girin."
      end
    end
  end

  def ask_yes_no(prompt)
    loop do
      raw = read_line(prompt)
      return false if raw.nil?

      case raw.downcase
      when "e", "evet", "y", "yes" then return true
      when "h", "hayir", "hayır", "n", "no" then return false
      else
        @output.puts "Lütfen 'e' (evet) veya 'h' (hayır) girin."
      end
    end
  end

  def read_line(prompt)
    @output.print prompt
    @output.flush if @output.respond_to?(:flush)
    line = @input.gets
    return nil if line.nil?

    line.strip
  end
end

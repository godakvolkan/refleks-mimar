#!/usr/bin/env ruby
# frozen_string_literal: true

# İsteğe bağlı üretken LLM süre ölçüm betiği.
# Oyunun çalışması için gerekli değildir; README'deki hız kıyasına gerçek ölçüm eklemek için kullanılır.
#
# Kullanım (OpenAI uyumlu uç nokta):
#   LLM_API_KEY="..." LLM_MODEL="gpt-4o-mini" ruby scripts/measure_llm.rb
#   İsteğe bağlı: LLM_API_URL="https://api.openai.com/v1/chat/completions"

require "json"
require "net/http"
require "time"
require "uri"

DEFAULT_URL = "https://api.openai.com/v1/chat/completions"
DEFAULT_MODEL = "gpt-4o-mini"

api_key = ENV.fetch("LLM_API_KEY") do
  warn "LLM_API_KEY ortam değişkeni tanımlı değil."
  warn 'Örnek: $env:LLM_API_KEY="anahtariniz"; ruby scripts/measure_llm.rb'
  exit 1
end.strip

if api_key.empty?
  warn "LLM_API_KEY boş olamaz."
  exit 1
end

api_url = ENV.fetch("LLM_API_URL", DEFAULT_URL)
model = ENV.fetch("LLM_MODEL", DEFAULT_MODEL)
uri = URI.parse(api_url)

prompt = <<~PROMPT
  Bir anlık ödeme altyapısında şüpheli işlemleri daha iyi yakalamak için tüm müşterilere ek doğrulama uyguluyoruz,
  ancak meşru müşterilerin ödeme tamamlama oranı düşüyor.
  1) İyileştirilecek özellik, 2) Olumsuz etki, 3) En uygun TRIZ çözümü başlıklarında kısa bir karar üret.
PROMPT

payload = {
  model: model,
  messages: [
    { role: "system", content: "Kısa ve net yanıt veren bir ödeme sistemleri mimarısın." },
    { role: "user", content: prompt }
  ]
}

http = Net::HTTP.new(uri.host, uri.port)
http.use_ssl = (uri.scheme == "https")
http.open_timeout = 10
http.read_timeout = 30

request = Net::HTTP::Post.new(uri.request_uri, {
  "Authorization" => "Bearer #{api_key}",
  "Content-Type" => "application/json"
})
request.body = JSON.generate(payload)

started_at = Process.clock_gettime(Process::CLOCK_MONOTONIC, :millisecond)
response = http.request(request)
elapsed_ms = Process.clock_gettime(Process::CLOCK_MONOTONIC, :millisecond) - started_at

unless response.code.to_i.between?(200, 299)
  warn "HTTP #{response.code}: #{response.body}"
  exit 1
end

puts "Tarih: #{Time.now.utc.iso8601}"
puts "Model: #{model}"
puts "Uç nokta: #{api_url}"
puts "Süre: #{elapsed_ms} ms (#{(elapsed_ms / 1000.0).round(2)} sn)"

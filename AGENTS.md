# Proje Kuralları (AGENTS.md)

Bu depo, anlık ödeme altyapısı için geliştirilmiş Ruby 3.4 tabanlı TRIZ karar oyununu içerir.

## Çalıştırma ve Test Komutları

- **Uygulamayı çalıştırma:**
  ```bash
  ruby yenilik.rb
  ```
- **Ağsız Minitest test paketini çalıştırma:**
  ```bash
  ruby -Ilib -e 'Dir.glob("test/*_test.rb").each { |f| require File.expand_path(f) }'
  ```
- **İsteğe bağlı üretken LLM gecikme ölçümü:**
  ```bash
  ruby scripts/measure_llm.rb
  ```

## Ruby Disiplini ve Mimari Kurallar

1. **Yalnızca standart kütüphane:** Harici gem eklenmez (`net/http`, `uri`, `json`, `minitest` standart kütüphaneden kullanılır).
2. **Tek tip JSON anahtarları:** API yanıtları `JSON.parse(body, symbolize_names: true)` ile okunur; kod içinde her yerde `Symbol` kullanılır.
3. **Güvenli erişim:** Zorunlu alanlar `fetch` ile, iç içe isteğe bağlı alanlar `dig` ile okunur; `&.` yalnızca `nil` olması meşru olan yerlerde kullanılır.
4. **Enumerable kullanımı:** Sıralama ve seçim `sort_by`, `max_by`, `select`, `sum` gibi Enumerable metotlarıyla yapılır.
5. **Monkey patch yasağı:** Standart kütüphane sınıfları açılmaz; `method_missing` kullanılmaz.
6. **Fail-closed ve doğrulama:** Doğrulanamayan model yanıtı puanlanmaz ve hiçbir koşulda rastgele değere düşülmez. Oyuncu veya model `other`/`none` seçtiğinde kapsam uyarısı verilir.
7. **Sır güvenliği:** API anahtarları (`JEV_API_KEY`, `COHERE_API_KEY`, `GEMINI_API_KEY`, `LLM_API_KEY`) asla koda, teste, README'ye veya commit geçmişine yazılmaz. Anahtarlar yalnızca `ENV` üzerinden okunur.
8. **Enjekte edilebilir bağımlılıklar:** `DecisionClient` HTTP katmanı, saat (`clock:`) ve uyku (`sleeper:`), `CLI` ise giriş/çıkış akışları enjekte edilebilir biçimde korunur; tüm testler ağsız ve beklemesiz (sahte `sleeper`) çalışır.
9. **Hız limiti dayanıklılığı:** HTTP `429` yanıtında `DecisionClient`, varsa `Retry-After` başlığına uyarak, yoksa doğrusal geri çekilmeyle çağrıyı sınırlı sayıda yeniden dener; başarısızsa fail-closed ile `doğrulanamadı (HTTP 429)` döner.

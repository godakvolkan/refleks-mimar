# Yenilik Algoritması — Anlık Ödeme Altyapısı TRIZ Karar Oyunu

Anlık ödeme altyapısından sorumlu bir yazılım mimarının mühendislik çelişkilerini **TRIZ** ilkeleriyle çözdüğü ve kararlarını arka planda **TypeSafe Jev** (System One Decision API) olasılıklarıyla karşılaştırdığı terminal oyunu.

- **Çalıştırma ortamı:** Ruby 3.4 (yalnızca standart kütüphane, gem gerekmez)
- **Komut:** `ruby yenilik.rb`

---

## Kurulum ve Anahtar Ayarı

1. Depoyu klonlayın ve Ruby 3.4 kullandığınızı doğrulayın:
   ```bash
   ruby -v
   ```
2. TypeSafe Jev API anahtarınızı ortam değişkeni olarak tanımlayın (`.env.example` dosyası yalnızca değişken adını içerir; anahtarlar asla repoya commit'lenmez):
   - **PowerShell (Windows):**
     ```powershell
     $env:JEV_API_KEY="anahtariniz"
     ```
   - **Bash / Zsh (Linux / macOS):**
     ```bash
     export JEV_API_KEY="anahtariniz"
     ```
   - İsteğe bağlı ortam değişkenleri:
     - `JEV_API_URL` (varsayılan: `https://api.typesafe.ai/v1/systemone`)
     - `JEV_MODEL` (varsayılan: `jev-latest`)
3. Oyunu başlatın:
   ```bash
   ruby yenilik.rb
   ```

> `JEV_API_KEY` tanımlı değilse program anlaşılır bir kurulum mesajı basar ve çalışmayı durdurur.

---

## Nasıl Oynanır?

Her menü ekranda gösterildiği anda Jev çağrısı arka planda (`Thread`) başlar; oyuncu kendi kararını verene kadar modelin olasılıklarını görmez.

1. **Niyet:** 3 hazır senaryodan biri seçilir ya da serbest metinle kendi probleminiz yazılır (3. hazır senaryo ödeme dışı bir niyettir ve fail-closed davranışını gösterir).
2. **İyileştirilecek özellik:** 5 sabit hedef + `other` seçeneği sunulur.
3. **Çelişki ve çözüm:**
   - Seçilen hedefe ait 3 olumsuz etki + `other` seçeneği sunulur.
   - 5 hedef × 3 etki = 15 çiftin tamamı için 2–3 TRIZ çözüm adayı + `none` seçeneği sunulur.
   - Her Jev isteği, önceki adımlardaki seçimleri bağlam (`state`) olarak alır; ilk sıradaki seçeneği kayırma eğilimini azaltmak için seçenek sırası her çağrıda karıştırılır ve olasılıklar kimliğe göre geri eşlenir.
4. **Karne:** Her adım için oyuncunun seçimi, Jev'in en yüksek olasılıklı ilk iki adayı, canlı API süresi (ms) ve ceza puanı renkli tablo olarak gösterilir.

### Puanlama, Seviyeler, Rozetler ve Fail-Closed

- **Satır cezası:** `((p_ilk - p_oyuncu) * 100).round` (ilk aday seçilirse ceza `0`).
- **Modelle uyum:** `100 - ortalama_ceza` (puanlanmayan satırlar ortalamaya girmez).
- **Seviyeler:** `85+` Refleks Mimar · `60–84` Dengeli Mühendis · `0–59` Çelişki Çırağı.
- **Rozetler:**
  - **Tam uyum:** 3 adımda da modelin ilk adayını seçmek.
  - **Kapsam bekçisi:** Model ile birlikte `other` (kapsam dışı) kararı vermek.
  - **Seri:** Art arda iki turda `85+` uyum yakalamak.
- **Fail-closed:** Oyuncu veya Jev `other`/`none` seçerse ya da API yanıtı doğrulamadan geçmezse (eksik/fazla kimlik, `1 ± 0,02` dışı toplam, HTTP 5xx, zaman aşımı) zorla puan üretilmez ve rastgele değere düşülmez. Kapsam dışı durumda kullanıcıya üç seçenek sunulur: niyeti yeniden yaz, aynı adımı tekrarla, turu bitir.
- **Renk kontrolü:** `NO_COLOR` tanımlıysa veya çıktı terminal değilse (`$stdout.tty? == false`) ANSI renkleri otomatik kapatılır.

---

## Fortune 500 Araştırması — Workday Sana ve TypeSafe Jev

### Şirket

**Workday**, Fortune 500 listesine ilk kez 2024 yılında girdi ([Fortune, 2024](https://fortune.com/2024/06/05/fortune-500-workday-hr-software-company-debut/)). 2026 Fortune 500 sıralamasında **430. sırada** yer almakta olup ([Fortune Workday profili](https://fortune.com/company/workday/fortune500/)), 31 Ocak 2026'da biten mali yıl geliri 9.552 milyon dolar olarak raporlanmıştır.

### Problem

Workday, 13 Ekim 2026'daki Workday Rising etkinliğinde **Sana**'yı yeni **Workday Home** olarak duyurdu ([Workday Newsroom](https://newsroom.workday.com/)). Buradaki temel mühendislik problemi, çalışanın doğal dilde başlattığı bir isteği (ör. izin talebi veya toplantı planlama) yalnızca metinle yanıtlamak yerine gerçek zamanlı olarak üzerinde işlem yapılabilen etkileşimli bir arayüze (tarih seçici, canlı takvim, onay kartı vb.) dönüştürmektir.

Duyuruya göre yeni Workday Home (Sana) deneyimi kurumların etkinleştirmesi için erişime açılmıştır; İK ve BT destek taleplerini çözen **Sana Concierge** ise erken benimseyen müşterilere sunulmuş olup genel erişimin 2027'nin ilk takvim çeyreğinde (Q1 2027) başlaması planlanmaktadır.

### Neden LLM yerine Jev?

- Workday yapay zekâ yöneticisi **Joel Hellermark**, arayüzü her seferinde baştan sona bir üretken LLM'e çizdirmeyi yavaş bulduğunu; bunun yerine hazır bileşenler arasından seçim yapan bir karar/sınıflandırma modelinin anında yanıt verebildiğini belirtiyor ([The New Stack](https://thenewstack.io/workday-is-using-typesafes-jev-to-build-user-interfaces-on-the-fly/)).
- Workday seçim mantığını sabit kurallarla kodlamak yerine tasarım sistemindeki atomik bileşenleri Jev'e veriyor; Jev serbest metin üretmeden en fazla 255 seçenek arasından kalibreli olasılık dağılımı döndürüyor (aynı kaynak).
- Workday ürün yöneticisi **Max Wessel**, genel amaçlı LLM'lerin çıktıyı token token baştan ürettiği için bu yanıt hızına ulaşamadığını vurguluyor ([EnterpriseZine](https://enterprisezine.jp/article/detail/25449?p=2)).
- Hellermark, Workday'i Jev'i TypeSafe ile birlikte üretime alan ilk kurumsal şirket olarak tanımlıyor ([iTWire](https://itwire.com/business-it-news/data/workdays-joel-hellermark-on-jev-meta-work-and-why-ai-agents-need-deterministic-guardrails)).
- Workday, 2027 mali yılı 3. çeyrek (Q3 FY27) finansal sonuç görüşmesinde de TypeSafe AI / Jev iş birliğini ve yüksek hızlı model yönlendirme (model routing) katmanının verimliliğini öne çıkardı.

### Sınırlar

- 70–500 ms gecikme ve maliyet rakamları TypeSafe'in kendi beyanıdır; Workday, isim verilen bir üretken LLM ile kamuya açık ölçümlü bir karşılaştırma yayımlamamıştır.
- TypeSafe dokümantasyonu, Jev'in sayma, aritmetik ve tarih hesaplamalarında zorlandığını ve ilk sıradaki seçeneği kayırabildiğini belirtmektedir ([The New Stack](https://thenewstack.io/workday-is-using-typesafes-jev-to-build-user-interfaces-on-the-fly/)). Bu oyunda söz konusu yanlılığı azaltmak için seçenek sırası her çağrıda karıştırılır.
- TypeSafe'in "Fortune 500'ün üçte biri Jev kullanıyor" iddiası şirket ismi vermediği için kanıt olarak kullanılmamıştır.

---

## Karne Çıktısı ve Hız Karşılaştırması

> **Not:** Aşağıdaki örnek karne biçimi temsilidir. Canlı `JEV_API_KEY` ile tam bir tur çalıştırıldığında gerçek API yanıt süreleri ve olasılıkları bu bölüme yapıştırılmalıdır.

```text
TUR 1 · Senaryo: Herkese ek doğrulama
Adım       Sen                      Jev'in ilk iki adayı                   API      Ceza
Problem    Dolandırıcılık yakalama  %72 Dolandırıcılık, %18 Yanıt süresi   138 ms   0
Çelişki    Yanlış ret artar         %64 Yanlış ret, %22 Yanıt süresi       121 ms   0
Çözüm      Gri bölgeyi incele       %80 Risk bazlı doğrulama, %15 Gri b.   142 ms   65
-------------------------------------------------------------------------------------
Modelle uyum: 78/100 · Seviye: Dengeli Mühendis · Ortalama API: 134 ms
Hız notu: Jev ortalama 134 ms (canlı ölçüm, menü okunurken arka planda). Üretken LLM: 5–11 sn (ders referansı).
```

### LLM Hız Kıyası

- **TypeSafe Jev:** Her adımda `Process.clock_gettime(Process::CLOCK_MONOTONIC, :millisecond)` ile canlı ölçülür ve kullanıcı menüyü okurken arka planda çalıştığı için algılanan bekleme süresi sıfıra yakındır.
- **Üretken LLM (ders referansı):** 5–11 saniye.
- **İsteğe bağlı gerçek LLM ölçümü:** `LLM_API_KEY` tanımlayarak `ruby scripts/measure_llm.rb` betiği çalıştırılabilir; betik tarih, model adı ve milisaniye ölçümünü basar.

---

## Testler

Tüm testler ağsız çalışır; sahte HTTP yanıtları ve sahte saat yalnızca `test/` altındadır:

```bash
ruby -Ilib -e 'Dir.glob("test/*_test.rb").each { |f| require File.expand_path(f) }'
```

| Test Dosyası | Kapsam |
| --- | --- |
| `test/triz_matrix_test.rb` | 15 çiftin tamamı, `other`/`none` seçenekleri, `KeyError`, benzersiz kimlikler |
| `test/scorecard_test.rb` | Ceza hesabı (%80/%15 → 65, ilk aday → 0), puanlanmayan satırlar, seviye eşikleri, rozetler, `NO_COLOR` |
| `test/decision_client_test.rb` | Karıştırılmış sırayla kimlik eşleme, eksik/fazla kimlik, toplam hatası, bozuk JSON, HTTP 500, zaman aşımı, ms ölçümü |
| `test/fail_closed_test.rb` | Oyuncu veya model `other`/`none` seçimi, kapsam uyarısı, eksik API anahtarı |

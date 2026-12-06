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
2. Desteklenen karar modeli API anahtarlarından birini ortam değişkeni olarak tanımlayın (öncelik sırası: `JEV_API_KEY` → `COHERE_API_KEY` → `GEMINI_API_KEY`; `.env.example` yalnızca değişken adlarını içerir, anahtarlar asla repoya commit'lenmez):
   - **Cohere Rerank (ücretsiz Trial Key — önerilen, kredi kartı gerektirmez):**
     - **PowerShell (Windows):**
       ```powershell
       $env:COHERE_API_KEY="anahtariniz"
       ```
     - **Bash / Zsh (Linux / macOS):**
       ```bash
       export COHERE_API_KEY="anahtariniz"
       ```
   - **TypeSafe Jev (System One API):**
     ```powershell
     $env:JEV_API_KEY="anahtariniz"
     ```
   - **Google Gemini Decisions API (`gemini-decision-1`):**
     ```powershell
     $env:GEMINI_API_KEY="anahtariniz"
     ```
   - İsteğe bağlı model/uç nokta geçersiz kılma değişkenleri: `COHERE_MODEL` (`rerank-v3.5`), `JEV_MODEL` (`jev-latest`), `GEMINI_MODEL` (`gemini-decision-1`).
3. Oyunu başlatın:
   ```bash
   ruby yenilik.rb
   ```

> Hiçbir API anahtarı tanımlı değilse program anlaşılır bir kurulum mesajı basar ve çalışmayı durdurur.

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
- **Fail-closed:** Oyuncu veya Jev `other`/`none` seçerse ya da API yanıtı doğrulamadan geçmezse (eksik/fazla kimlik, `1 ± 0,02` dışı toplam, HTTP 4xx/5xx, zaman aşımı) zorla puan üretilmez ve rastgele değere düşülmez. Doğrulanamayan satırın hata nedeni HTTP koduyla birlikte gösterilir (ör. `doğrulanamadı (HTTP 429)`). Kapsam dışı durumda kullanıcıya üç seçenek sunulur: niyeti yeniden yaz, aynı adımı tekrarla, turu bitir.
- **Hız limiti dayanıklılığı (HTTP 429):** Ücretsiz Trial anahtarları dakikada az çağrıya izin verir. `DecisionClient`, `429` yanıtında (varsa `Retry-After` başlığına uyarak, yoksa doğrusal `1s, 2s` geri çekilmeyle) çağrıyı en çok iki kez yeniden dener; yine de başarısız olursa adım fail-closed ile `doğrulanamadı (HTTP 429)` işaretlenir.
- **Kısmi tur dürüstlüğü:** Bir turda 3 adımın tamamı puanlanmazsa (bazıları doğrulanamadıysa) uyum yalnızca puanlanan adımların ortalamasıdır; bu durumda seviye **"(kısmi)"** etiketiyle gösterilir ve karnede kaç adımın puanlandığını belirten bir uyarı satırı basılır. Böylece 3 adımdan yalnızca 1'i puanlanmışken yanıltıcı bir "tam" seviye verilmez.
- **Renk kontrolü:** `NO_COLOR` tanımlıysa veya çıktı terminal değilse (`$stdout.tty? == false`) ANSI renkleri otomatik kapatılır.

---

## Fortune 500 Araştırması — Workday Sana ve TypeSafe Jev

### Şirket

**Workday**, Fortune 500 listesine ilk kez 2024 yılında girdi ([Fortune, 2024](https://fortune.com/2024/06/05/fortune-500-workday-hr-software-company-debut/)). 2026 Fortune 500 sıralamasında **430. sırada** yer almakta olup ([Fortune Workday profili](https://fortune.com/company/workday/fortune500/)), 31 Ocak 2026'da biten mali yıl geliri 9.552 milyon dolar olarak raporlanmıştır.

### Problem

Workday, 13 Ekim 2026'daki Workday Rising etkinliğinde **Sana**'yı yeni **Workday Home** olarak duyurdu ([Workday Newsroom](https://newsroom.workday.com/)). Workday'in duyurusuna göre buradaki temel mühendislik problemi, çalışanın doğal dilde başlattığı bir isteği (ör. izin talebi veya toplantı planlama) yalnızca metinle yanıtlamak yerine gerçek zamanlı olarak üzerinde işlem yapılabilen etkileşimli arayüzlere (tarih seçici, canlı takvim, onay kartı vb.) dönüştürmektir. (Arayüzün "her doğal dil isteğinde" bu dönüşümü yaptığı yönündeki ayrıntı resmi duyuruda bu kesinlikte doğrulanmamaktadır; burada yalnızca duyurunun verdiği örnekler aktarılmıştır.)

Resmi duyuru, yeni Workday Home (Sana) deneyiminin **şu anda erişilebilir ("available now")** olduğunu ve yöneticilerin bu deneyimi ne zaman etkinleştireceğini seçebileceğini belirtmektedir; dolayısıyla tüm müşterilere koşulsuz ve aynı anda açılmış değildir. İK ve BT destek taleplerini çözen **Sana Concierge** ise erken benimseyen müşterilere sunulmuş olup genel erişimin 2027'nin ilk takvim çeyreğinde (Q1 2027) başlaması planlanmaktadır ([Workday Newsroom](https://newsroom.workday.com/)).

### Neden LLM yerine Jev?

- Workday yapay zekâ yöneticisi **Joel Hellermark**, arayüzü her seferinde baştan sona bir üretken LLM'e çizdirmeyi yavaş bulduğunu; bunun yerine hazır bileşenler arasından seçim yapan bir karar/sınıflandırma modelinin anında yanıt verebildiğini belirtiyor ([The New Stack](https://thenewstack.io/workday-is-using-typesafes-jev-to-build-user-interfaces-on-the-fly/)).
- Workday seçim mantığını sabit kurallarla kodlamak yerine tasarım sistemindeki atomik bileşenleri Jev'e veriyor; Jev serbest metin üretmeden en fazla 255 seçenek arasından kalibreli olasılık dağılımı döndürüyor (aynı kaynak).
- Workday ürün yöneticisi **Max Wessel**, genel amaçlı LLM'lerin çıktıyı token token baştan ürettiği için bu yanıt hızına ulaşamadığını vurguluyor ([EnterpriseZine](https://enterprisezine.jp/article/detail/25449?p=2)).
- Joel Hellermark, Jev'in deterministik güvence sınırları (deterministic guardrails) içinde çalışmasının Workday için neden önemli olduğunu ayrıntılandırıyor ([iTWire](https://itwire.com/business-it-news/data/workdays-joel-hellermark-on-jev-meta-work-and-why-ai-agents-need-deterministic-guardrails)). (Not: "Workday, Jev'i üretime alan *ilk* kurumsal şirkettir" ifadesi bu kaynakta açıkça doğrulanmadığı için kullanılmamıştır.)

### Sınırlar

- 70–500 ms gecikme ve maliyet rakamları TypeSafe'in kendi beyanıdır; Workday, isim verilen bir üretken LLM ile kamuya açık ölçümlü bir karşılaştırma yayımlamamıştır.
- TypeSafe dokümantasyonu, Jev'in sayma, aritmetik ve tarih hesaplamalarında zorlandığını ve ilk sıradaki seçeneği kayırabildiğini belirtmektedir ([The New Stack](https://thenewstack.io/workday-is-using-typesafes-jev-to-build-user-interfaces-on-the-fly/)). Bu oyunda söz konusu yanlılığı azaltmak için seçenek sırası her çağrıda karıştırılır.
- TypeSafe'in "Fortune 500'ün üçte biri Jev kullanıyor" iddiası şirket ismi vermediği için kanıt olarak kullanılmamıştır.

---

## Karne Çıktısı ve Hız Karşılaştırması

Aşağıdaki çıktı, **6 Aralık 2026** tarihinde canlı **Cohere Rerank (`rerank-v3.5`)** API ile çalıştırılan gerçek iki turun (1. tur: ödeme senaryosu, 2. tur: ödeme dışı fail-closed demosu) doğrudan terminal çıktısıdır:

```text
TUR 1 · Senaryo: Herkese ek doğrulama
Adım       Sen                      Cohere Rerank ilk iki aday             API      Ceza
Problem    Dolandırıcılık yakalama  %46 Dolandırıcılık yakalama, %18 Dene… 680 ms   0
Çelişki    Yanlış ret artar         %49 Yanlış ret artar, %32 Manuel ince… 638 ms   0
Çözüm      Risk bazlı doğrulama     %57 Risk bazlı doğrulama, %21 Hiçbiri  336 ms   0
-------------------------------------------------------------------------------------
Modelle uyum: 100/100 · Seviye: Refleks Mimar · Ortalama API: 551 ms
Rozetler: Tam uyum
Hız notu: Cohere Rerank ortalama 551 ms (canlı ölçüm, menü okunurken arka planda). Üretken LLM: 5–11 sn (ders referansı).

TUR 2 · Senaryo: Ödeme dışı niyet (fail-closed demosu)
[Kapsam uyarısı] Problem adımı kapsam dışı olarak işaretlendi (kapsam dışı (ortak karar)). Zorla puan üretilmedi.
Adım       Sen                      Cohere Rerank ilk iki aday             API      Ceza
Problem    Diğer (kapsam dışı)      %61 Diğer (kapsam dışı), %10 Tekrarlı… 353 ms   kapsam dışı
-------------------------------------------------------------------------------------
Modelle uyum: Puanlanmadı · Seviye: Puanlanmadı · Ortalama API: 353 ms
Rozetler: Kapsam bekçisi
Hız notu: Cohere Rerank ortalama 353 ms (canlı ölçüm, menü okunurken arka planda). Üretken LLM: 5–11 sn (ders referansı).

TURLAR ÖZETİ
Tur   Senaryo                      Uyum         Seviye             Rozetler
-------------------------------------------------------------------------------------
1     Herkese ek doğrulama         100/100      Refleks Mimar      Tam uyum
2     Ödeme dışı niyet (fail-clos… Puanlanmadı  Puanlanmadı        Kapsam bekçisi
```

> **Soğuk başlangıç uyarısı (dürüstlük notu):** Yukarıdaki `336–680 ms` değerleri **ısınmış** (ard arda) çağrılara aittir. Oturumun **ilk** Cohere çağrısı, bağlantı kurulumu + sağlayıcı soğuk başlangıcı nedeniyle **birkaç saniye** sürebilir ve 5 sn'lik zaman aşımını aşarsa o adım `model yanıtı alınamadı → doğrulanamadı` olarak işaretlenir (fail-closed; zorla puan üretilmez). Farklı bir makinede alınan gerçek bir çalıştırmada ilk adım bu şekilde zaman aşımına düşmüş, sonraki adımlar `~350–1000 ms` dönmüştür:
>
> ```text
> Problem    Tekrarlı ödeme önleme    model yanıtı alınamadı                 11110 ms doğrulanamadı
> Çelişki    Meşru tekrar reddi       %60 Meşru tekrar reddi, %27 Yazma gec… 1023 ms  0
> Çözüm      Anahtar + gövde özeti    %56 İşlem başına anahtar, %35 Hiçbiri  346 ms   48
> ```
>
> Yani "refleks hızı" ısınmış çağrılar için geçerlidir; ilk çağrı için garanti edilmez. Program bu durumu çökerek değil, fail-closed ile dürüstçe karşılar.

### LLM Hız Kıyası

- **Karar Modeli (Cohere Rerank `rerank-v3.5`, canlı ölçüm):** Isınmış çağrılarda adım başına `336–680 ms` (tur ortalaması `353–551 ms`). Bu değerler dış bir kaynaktan değil, **bu projenin kendi terminal çıktısından** (6 Aralık 2026, Windows/Ruby 3.4 ortamı) gelen ölçümlerdir. **İlk (soğuk) çağrı birkaç saniye sürebilir** (yukarıdaki soğuk başlangıç uyarısına bakın); zaman aşımını aşarsa adım fail-closed ile `doğrulanamadı` işaretlenir. Çağrı kullanıcı menüyü okurken arka planda yapıldığı için ısınmış çağrılarda algılanan bekleme süresi sıfıra yakındır. Aynı `DecisionClient` arayüzü `JEV_API_KEY` verildiğinde TypeSafe Jev (`jev-latest`), `GEMINI_API_KEY` verildiğinde Gemini Decision (`gemini-decision-1`) ile de doğrudan çalışır.
- **Üretken LLM — yalnızca ders referansı (`5–11 sn`):** Bu rakam **doğrulanmış, adil bir kıyaslama değildir.** Kaynağı, modeli, donanımı, istek içeriği ve ölçüm yöntemi belirtilmemiştir; yalnızca derste anılan kaba bir büyüklük mertebesidir. Karar modeli ile üretken LLM mimarilerinin farkını (seçenek kümesine olasılık vermek ↔ token token metin üretmek) göstermek için anılır; birebir hız iddiası olarak okunmamalıdır.
- **Aynı ortamda doğrulanmış kıyas için:** `LLM_API_KEY` tanımlayarak `ruby scripts/measure_llm.rb` betiği çalıştırılabilir; betik aynı makinede gerçek bir üretken LLM'e tek istek atıp tarih, model adı ve milisaniye ölçümünü basar. Adil bir karşılaştırma ancak bu şekilde, model ve koşul belirtilerek yapılmalıdır.

---

## Testler

Tüm testler ağsız çalışır; sahte HTTP yanıtları ve sahte saat yalnızca `test/` altındadır:

```bash
ruby -Ilib -e 'Dir.glob("test/*_test.rb").each { |f| require File.expand_path(f) }'
```

| Test Dosyası | Kapsam |
| --- | --- |
| `test/triz_matrix_test.rb` | 15 çiftin tamamı, `other`/`none` seçenekleri, `KeyError`, benzersiz kimlikler |
| `test/scorecard_test.rb` | Ceza hesabı (%80/%15 → 65, ilk aday → 0), puanlanmayan satırlar + **kısmi tur etiketi**, seviye eşikleri, rozetler, `NO_COLOR` |
| `test/decision_client_test.rb` | Karıştırılmış sırayla kimlik eşleme, eksik/fazla kimlik, toplam hatası, bozuk JSON, HTTP 500 (kod mesajı), zaman aşımı, ms ölçümü, **429 yeniden deneme / `Retry-After` / deneme limiti** |
| `test/fail_closed_test.rb` | Oyuncu veya model `other`/`none` seçimi, kapsam uyarısı, eksik API anahtarı |

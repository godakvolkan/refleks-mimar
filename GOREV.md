# Yazılım Mühendisliği için Yenilik Algoritması — Güncel Ödev Planı

6 Aralık 2026 · Volkan Godak

## Özet

Proje, anlık ödeme altyapısı için bir TRIZ karar oyunudur ve ödevin 100 puan kriterlerinin tamamını hedefler. Araştırma vakası Workday Sana ve TypeSafe Jev'dir.

| Alan | Bilgi |
| --- | --- |
| Uygulama konusu | Anlık ödeme sistemleri için TRIZ karar oyunu |
| Araştırma vakası | Workday Sana ve TypeSafe Jev |
| Teslim | 7 Aralık 2026 Pazartesi, 09.00 · bireysel · herkese açık GitHub deposu |
| Çalıştırma | `ruby yenilik.rb` (Ruby 3.4, yalnızca standart kütüphane) |
| Hedef puan | 100 (85 puan şartları + canlı ms ölçümü, LLM kıyası, fail-closed, renkli karne, çoklu tur) |

## Proje fikri

Oyuncu, anlık ödeme altyapısından sorumlu yazılım mimarı rolündedir. Bir mühendislik sorununu tarif eder, iyileştireceği özelliği seçer, bu değişiklikten olumsuz etkilenecek özelliği belirler ve TRIZ ilkelerinden uyarlanan çözüm adaylarını değerlendirir. TypeSafe Jev aynı seçenekleri arka planda değerlendirir; tur sonunda terminal, oyuncunun seçimlerini modelin olasılıklarıyla karşılaştırır.

Örnek problem: şüpheli işlemleri daha iyi yakalamak için tüm müşterilere ek doğrulama uygulamak. Güvenlik kontrolü güçlenirken meşru müşterilerin ödeme tamamlama oranı düşebilir. Ek doğrulamayı risk seviyesine göre uygulamak, kontrolü işlemin koşullarına göre değiştiren bir çözüm adayıdır (TRIZ #15 Dinamiklik).

Alan ödeme altyapısı olsa da problemler genel backend mühendisliği problemleridir: gecikme, kapasite, tutarlılık, idempotency, denetlenebilirlik. Ödeme dışı bir niyet yazıldığında modelin `other` seçmesi beklenir; bu durum fail-closed davranışının demosu olarak kullanılır.

## Fortune 500 araştırması — Workday Sana ve TypeSafe Jev

Workday, 13 Ekim 2026'daki Workday Rising etkinliğinde Sana'yı yeni Workday Home yaptı. Sana'nın dinamik arayüzünü TypeSafe Jev seçiyor. README bu vakayı dört başlıkta anlatacak: şirket, problem, neden LLM yerine Jev ve sınırlar.

### Şirket

Workday, Fortune 500 listesine ilk kez 2024'te girdi ([Fortune, 2024](https://fortune.com/2024/06/05/fortune-500-workday-hr-software-company-debut/)). Fortune'un Workday profil sayfası 31 Ocak 2026'da biten mali yıl için 9.552 milyon dolar gelir gösteriyor, ancak 2026 sıra numarasını göstermiyor ([Fortune profil](https://fortune.com/company/workday/fortune500/)).

### Problem

Kullanıcının doğal dilde başlattığı isteği, üzerinde işlem yapabileceği bir arayüze gerçek zamanlı çevirmek gerekiyor. Sana, çalışan izin istediğinde tarih seçiciyi, toplantı istediğinde canlı takvimi gösteriyor ve işlemi kullanıcı onaylayınca tamamlıyor ([CXOtoday, Workday duyurusu](https://cxotoday.com/media-coverage/sana-is-the-new-workday-home-a-dynamic-agentic-experience-built-to-finish-the-work-not-just-answer-questions/)).

### Neden LLM yerine Jev

- Workday'in yapay zekâ yöneticisi Joel Hellermark, arayüzü baştan sona LLM'e ürettirmeyi yavaş buluyor. Hazır bileşenlerden seçim yapan bir sınıflandırma modeli ise anında yanıt verebiliyor ([The New Stack](https://thenewstack.io/workday-is-using-typesafes-jev-to-build-user-interfaces-on-the-fly/)).
- Workday seçim mantığını kodlamadı. Jev'e tüm atomik bileşenleri verdi; Jev en fazla 255 seçenekten birini olasılığıyla döndürüyor ve metin üretmiyor (aynı kaynak).
- Workday ürün yöneticisi Max Wessel'e göre genel LLM'ler çıktıyı baştan sona ürettiği için bu hızı yakalayamıyor ([EnterpriseZine](https://enterprisezine.jp/article/detail/25449?p=2)).
- Hellermark, Workday'i Jev'i TypeSafe ile birlikte üretime alan ilk şirket olarak tanımlıyor ([iTWire](https://itwire.com/business-it-news/data/workdays-joel-hellermark-on-jev-meta-work-and-why-ai-agents-need-deterministic-guardrails)).

### Sınırlar

- 70–500 ms gecikme ve maliyet rakamları TypeSafe'in kendi beyanıdır. Workday, isim verilen bir LLM ile ölçümlü karşılaştırma yayımlamadı.
- TypeSafe'in dokümantasyonu Jev'in sayma, aritmetik ve tarihlerde zorlandığını, ilk sıradaki seçeneği kayırdığını belirtiyor (The New Stack). Bu nedenle oyunda seçenek sırası her çağrıda karıştırılır.
- TypeSafe'in "Fortune 500'ün üçte biri Jev kullanıyor" iddiası isim vermiyor; README'de kullanılmaz.

### Doğrulanacaklar

- [ ] Workday'in 2026 Fortune 500 sırası: Fortune listesinden bakılacak. Doğrulanamazsa README'de yalnızca "Fortune 500 şirketi" yazılacak.
- [ ] Workday Home ve Sana Concierge erişim durumu: CXOtoday metni bunu söylemiyor; Workday newsroom'daki asıl duyuru açılıp kontrol edilecek.
- [ ] Çeyrek görüşmesindeki model yönlendirme ifadesi: döküm açılıp alıntı ve link README'ye eklenecek; bulunamazsa çıkarılacak.
- [ ] CXOtoday linki, Workday newsroom'daki asıl duyurunun linkiyle değiştirilecek.

## Dört adımlı terminal akışı

Her menü gösterildiği anda Jev çağrısı arka plan iş parçacığında başlar; kullanıcı modelin cevabını karneye kadar görmez.

1. **Niyet.** Kullanıcı üç hazır senaryodan birini yükler ya da kendi problemini yazar. Boş girişte niyet yeniden istenir.
2. **İyileştirilecek özellik.** Program 5 sabit hedef ve `other` seçeneğini gösterir. Jev, niyet ve aynı listeyle arka planda çağrılır.
3. **Çelişki ve çözüm.**
   1. Program, seçilen hedefe ait 3 olumsuz etki ve `other` seçeneğini gösterir. Jev aynı listeyi değerlendirir.
   2. Seçilen hedef ve olumsuz etki çiftinden 2–3 çözüm adayı ve `none` seçeneği gelir. Jev aynı listeyi değerlendirir.
   3. Her Jev isteği, kullanıcının önceki adımlardaki seçimlerini bağlam olarak alır.
4. **Karne.** Üç adımın her biri için oyuncunun seçimi, Jev'in ilk iki adayı ve olasılıkları, API yanıt süresi ve ceza puanı gösterilir. Kullanıcı yeni tura geçer ya da çıkar; çıkışta tüm turların özeti basılır.

**Fail-closed dalları:** Oyuncu `other`/`none` seçerse ya da Jev'in en güçlü adayı `other`/`none` olursa program kapsam uyarısı verir ve zorla puan üretmez. Kullanıcıya üç seçenek sunulur: niyeti yeniden yaz, aynı adımı tekrarla, turu bitir.

**Hazır senaryolar:** (1) Herkese ek doğrulama ile dolandırıcılık yakalama, (2) Kampanya gününde saniyedeki işlem kapasitesini artırma, (3) Ödeme dışı bir niyet: "Mobil uygulamamın ikon tasarımını yenilemek istiyorum". Üçüncü senaryo fail-closed demosudur.

## Çelişki matrisi

Matris 5 hedef × 3 olumsuz etki = 15 çiftin hepsini destekler; böylece menüden yapılan hiçbir seçim "desteklenmeyen çift" ekranına düşmez. Her olumsuz etki menüsüne `other`, her çözüm menüsüne `none` eklenir; bu ikisi fail-closed dalını tetikler. Parantez içindeki numaralar Altshuller'in 40 ilkesinden uyarlanan ilkelerdir.

| Hedef (iyileştirilecek) | Olumsuz etki | Çözüm adayları |
| --- | --- | --- |
| Dolandırıcılığı yakalama | Yanlış ret ve ödemeden vazgeçme artar | Risk bazlı ek doğrulama (#15) · Gri bölgeyi incelemeye gönderme (#1) · Eşiği işlem grubuna göre ayarlama (#3) |
| Dolandırıcılığı yakalama | Ödeme yanıt süresi uzar | Hızlı ön skor, gri bölgede derin kontrol (#1) · Risk özniteliklerini önceden hesaplama (#10) |
| Dolandırıcılığı yakalama | Manuel inceleme yükü artar | İnceleme kuyruğunu risk skoruna göre önceliklendirme (#3) · Analist kararlarını kurallara geri besleme (#23) |
| Ödeme yanıt süresi | Risk kontrollerinin kapsamı daralır | Hızlı ön kontrol ve kademeli inceleme (#1) · Sık kullanılan öznitelikleri önceden hesaplama (#10) |
| Ödeme yanıt süresi | Altyapı maliyeti artar | Sık okunan verileri önbellekleme (#10) · Ağır işleri asenkron kuyruğa alma (#24) |
| Ödeme yanıt süresi | Önbellek bayatlığı, tutarsız bakiye | Kritik okumada önbelleği atlama (#3) · Olay tabanlı önbellek geçersizleştirme (#23) |
| Tekrarlı ödeme önleme | Yazma gecikmesi artar | İşlem anahtarı ile atomik benzersizlik kontrolü (#10) · Tekrar gelen isteğe saklanan sonucu döndürme (#20) |
| Tekrarlı ödeme önleme | Anahtar deposu sürekli büyür | Anahtarlara saklama süresi (TTL) koyma (#34) · Anahtar tablosunu zamana göre bölümleme (#1) |
| Tekrarlı ödeme önleme | Meşru tekrar ödemeler reddedilir | Anahtarı istemcide işlem başına üretme (#10) · Anahtar ile istek gövdesi özetini birlikte kontrol etme (#3) |
| Saniyedeki işlem kapasitesi | Aynı hesaptaki işlem sırası bozulur | Hesap bazında bölümleme ve sıralama (#1) · Bağımsız hesapları paralel işleme (#7) |
| Saniyedeki işlem kapasitesi | Çift harcama riski doğar | Sürüm kontrolüyle iyimser eşzamanlılık (#11) · Bakiye düşümünü tek atomik işlemde yapma (#5) |
| Saniyedeki işlem kapasitesi | Hata ayıklama zorlaşır | Korelasyon kimliğiyle dağıtık izleme (#24) · Yapılandırılmış loglama (#2) |
| Denetlenebilirlik | Ödeme yanıt süresi uzar | Transactional outbox ile olayı işlemle birlikte kaydetme (#10) · Ayrıntılı raporu arka planda hazırlama (#24) |
| Denetlenebilirlik | Kişisel veri sızıntısı riski artar | Loglarda maskeleme ve tokenizasyon (#2) · Denetim kayıtlarına rol bazlı erişim (#3) |
| Denetlenebilirlik | Depolama maliyeti artar | Sıcak ve soğuk katman ayrımı (#1) · Yasal saklama süresine göre arşivleme (#34) |

Kullanılan ilkeler: #1 Bölümleme, #2 Ayırma, #3 Yerel kalite, #5 Birleştirme, #7 İç içe yerleştirme, #10 Ön etki, #11 Önceden tedbir, #15 Dinamiklik, #20 Faydalı eylemin sürekliliği, #23 Geri besleme, #24 Aracı, #34 Atma ve yenileme.

**Kodda:** `TrizMatrix::PAIRS` dondurulmuş (`freeze`) bir Hash olur; anahtar `[hedef_id, etki_id]` Symbol çiftidir. Okuma `fetch` ile yapılır; bilinmeyen çift sessiz `nil` yerine `KeyError` fırlatır, CLI bunu kapsam uyarısına çevirir. Seçenek kimlikleri sabittir (ör. `:risk_based_step_up`), Jev'e gönderilen etiketler bu kimliklerden üretilir.

## Jev entegrasyonu, puanlama ve gecikme

Ceza, modelin ilk adayına verdiği olasılık ile oyuncunun seçtiği adaya verdiği olasılık arasındaki farkın yüzde puan karşılığıdır. Doğrulanamayan model yanıtı puanlanmaz ve hiçbir koşulda rastgele değere düşülmez.

### Jev istemcisi

- İstek biçimi, kod yazılmadan önce TypeSafe'in güncel API dokümantasyonundan alınır; alan adları tahmin edilmez.
- Her menüde sabit kimlikli seçenekler gönderilir. Jev ilk sıradaki seçeneği kayırabildiği için liste her çağrıda karıştırılır; olasılıklar kimliğe göre geri eşlenir.
- Anahtar `ENV.fetch("JEV_API_KEY")` ile okunur. Anahtar yoksa `KeyError` yakalanır ve kurulum adımını gösteren anlaşılır bir mesaj basılır.
- Zaman aşımı: bağlantı ve okuma için 5 saniye. Aşılırsa satır "model yanıtı alınamadı" olarak işaretlenir.
- Jev'e erişim olmazsa ödevin izin verdiği başka bir Decision API aynı arayüzün arkasına takılır (`DecisionClient` tek bir `decide(question:, options:, context:)` metodu sunar).

### Yanıt doğrulama

Aşağıdakilerden biri tutmazsa satır puanlanmaz ve karnede gri "doğrulanamadı" olarak görünür:

- Gönderilen her kimlik yanıtta var, fazladan kimlik yok.
- Her olasılık 0 ile 1 arasında bir sayı.
- Olasılıkların toplamı 1 ± 0,02.
- HTTP durumu 2xx ve gövde geçerli JSON.

### Puanlama

- Satır cezası = `((p_ilk - p_oyuncu) * 100).round`. Oyuncu ilk adayı seçerse ceza 0'dır. Örnek: model ilk adaya %80, oyuncunun seçtiğine %15 verdiyse ceza 65.
- Tur cezası = puanlanan satırların ortalaması (puanlanmayan satır ortalamaya girmez). Karne bunu "modelle uyum" olarak adlandırır: uyum = 100 - tur cezası.
- Seviyeler: uyum 85+ Refleks Mimar, 60–84 Dengeli Mühendis, 0–59 Çelişki Çırağı.
- Rozetler: "Tam uyum" (üç adımda da ilk aday), "Kapsam bekçisi" (Jev ile birlikte `other` seçmek), "Seri" (art arda iki turda uyum 85+).

### Fail-closed

Oyuncu `other`/`none` seçerse ya da Jev'in en yüksek olasılıklı adayı `other`/`none` olursa adım puanlanmaz. Program kapsam uyarısı verir ve yeniden giriş seçeneklerini sunar.

### Gecikme ölçümü ve LLM kıyası

- Her Jev çağrısı `Process.clock_gettime(Process::CLOCK_MONOTONIC, :millisecond)` ile ölçülür; karnede her satırın ms değeri ve tur ortalaması gösterilir.
- Çağrı kullanıcı menüyü okurken arka planda yapıldığı için kullanıcı bu süreyi beklemez; karne bunu ayrıca belirtir.
- Karşılaştırma iki satırdır: ödev metnindeki 5–11 saniye "ders referansı" olarak etiketlenir. Ek olarak `scripts/measure_llm.rb` aynı senaryoyu bir üretken LLM'e bir kez sorar ve süreyi ölçer; sonuç, tarih ve model adıyla README'ye yazılır. Bu betik isteğe bağlıdır ve oyunun çalışması için gerekmez.

## Karne tasarımı

Karne, sabit genişlikli sütunlardan oluşan renkli bir terminal tablosudur ve gem gerektirmez. Renkler ANSI kaçış kodlarıyla verilir; `NO_COLOR` ortam değişkeni tanımlıysa ya da çıktı terminal değilse (`$stdout.tty?` false) renk kapatılır.

| Ceza | Renk |
| --- | --- |
| 0–10 | Yeşil |
| 11–40 | Sarı |
| 41+ | Kırmızı |
| Puanlanmadı (doğrulanamadı, kapsam dışı) | Gri |

Tasarım örneği (olasılık ve ms değerleri temsilidir; README'ye gerçek bir turun çıktısı konur):

```
TUR 1 · Senaryo: Herkese ek doğrulama
Adım       Sen                     Jev'in ilk iki adayı                    API      Ceza
Problem    Dolandırıcılık yakalama  %72 Dolandırıcılık, %18 Yanıt süresi     138 ms   0
Çelişki    Yanlış ret artar         %64 Yanlış ret, %22 Yanıt süresi        121 ms   0
Çözüm      Gri bölgeyi incele      %80 Risk bazlı doğrulama, %15 Gri b.   142 ms   65
-----------------------------------------------------------------------------------
Modelle uyum: 78/100 · Seviye: Dengeli Mühendis · Ortalama API: 134 ms
Hız notu: Jev ortalama 134 ms (canlı ölçüm). Üretken LLM: 5–11 sn (ders referansı).
```

Çıkışta "Turlar" tablosu her turun senaryosunu, uyumunu, seviyesini ve kazanılan rozetleri listeler.

## Dosya yapısı ve Ruby disiplini

| Dosya | İçerik |
| --- | --- |
| `yenilik.rb` | Giriş noktası; yalnızca `CLI.new.run` çağırır |
| `lib/cli.rb` | Menüler, giriş doğrulama, arka plan çağrıları (`Thread`), fail-closed dalları, çoklu tur |
| `lib/scenarios.rb` | Üç hazır senaryo |
| `lib/triz_matrix.rb` | Hedefler, olumsuz etkiler, 15 çift ve çözüm adayları |
| `lib/decision_client.rb` | Net::HTTP + URI + JSON ile Jev istemcisi, yanıt doğrulama, ms ölçümü; HTTP katmanı ve saat enjekte edilebilir |
| `lib/scorecard.rb` | Ceza, uyum, seviye, rozet hesabı ve renkli karne çıktısı |
| `scripts/measure_llm.rb` | İsteğe bağlı üretken LLM süre ölçümü |
| `test/` | Ağsız Minitest testleri |
| `.ruby-version` | `3.4` |
| `.gitignore` | `.env` ve yerel dosyalar |
| `.env.example` | Yalnızca değişken adı: `JEV_API_KEY=` |
| `AGENTS.md` | Proje kuralları, çalıştırma ve test komutları |
| `CLAUDE.md` | `AGENTS.md` dosyasına sembolik bağ (`ln -s AGENTS.md CLAUDE.md`) |
| `README.md` | Kurulum, anahtar ayarı, Workday analizi ve kaynaklar, gerçek karne çıktısı, hız ölçümü |

**Ruby kuralları (AGENTS.md'ye de yazılır):**

- JSON anahtar türü tek tiptir: API yanıtı `JSON.parse(body, symbolize_names: true)` ile okunur ve kod içinde her yerde Symbol kullanılır.
- Zorunlu alanlar `fetch` ile, iç içe isteğe bağlı alanlar `dig` ile okunur; `&.` yalnızca `nil` olması meşru olan yerlerde kullanılır.
- Sıralama ve seçim `sort_by`, `max_by`, `select`, `sum` gibi Enumerable metotlarıyla yapılır.
- Monkey patch ve `method_missing` yasaktır; sınıflar standart kütüphane sınıflarını açmaz.
- API anahtarı koda, teste, README'ye ve commit'e girmez.

**Windows notu:** Depo Windows'ta hazırlanırsa sembolik bağ için `git config core.symlinks true` ve geliştirici modu gerekir. Push sonrası GitHub'da `CLAUDE.md` dosyasının sembolik bağ olarak göründüğü kontrol edilir.

## Testler

Tüm testler ağsız çalışır; sahte API yanıtları ve sahte saat yalnızca `test/` altında bulunur. Çalıştırma komutu: `ruby -Ilib -e 'Dir.glob("test/*_test.rb").each { |f| require File.expand_path(f) }'`

| Test dosyası | Doğruladığı davranış |
| --- | --- |
| `test/triz_matrix_test.rb` | 15 çiftin hepsi en az 2 çözüm döndürür; her çözüm menüsünde `none`, her etki menüsünde `other` vardır; bilinmeyen çift `KeyError` fırlatır; tüm kimlikler benzersizdir |
| `test/scorecard_test.rb` | %80 / %15 → ceza 65; ilk aday seçilince ceza 0; puanlanmayan satır ortalamaya girmez; seviye eşikleri (84 / 85, 59 / 60); rozet koşulları; `NO_COLOR` ile renksiz çıktı |
| `test/decision_client_test.rb` | Geçerli sahte yanıt kimliklere doğru eşlenir (karıştırılmış sırayla); eksik kimlik, fazla kimlik, toplamı tutmayan olasılık, bozuk JSON, HTTP 500 ve zaman aşımı "doğrulanamadı" döner; sahte saatle ms doğru hesaplanır |
| `test/fail_closed_test.rb` | Oyuncu ya da model `other`/`none` seçince adım puanlanmaz ve kapsam uyarısı üretilir |

## Uygulama sırası ve teslim kontrol listesi

En büyük risk API erişimidir; bu yüzden ilk iş Jev'e gerçek bir istek atmaktır. Geri kalan sıra, testi en kolay parçadan kullanıcı arayüzüne doğru ilerler.

1. Jev API anahtarını ve dokümantasyonu doğrula; tek bir test isteği at. Erişim yoksa alternatif Decision API'ye hemen geç.
2. `triz_matrix.rb` ve `scorecard.rb` dosyalarını testleriyle birlikte yaz; testler yeşil olmadan ilerleme.
3. `decision_client.rb` dosyasını enjekte edilebilir HTTP katmanı ve doğrulama testleriyle yaz.
4. `cli.rb` akışını arka plan çağrıları ve fail-closed dallarıyla kur.
5. Renkli karneyi, seviyeleri, rozetleri ve tur özetini ekle.
6. README, AGENTS.md ve CLAUDE.md bağını tamamla.

### Teslim öncesi kontrol

- [ ] Gerçek API ile tam tur: niyet → problem → çelişki → çözüm → karne, ms değerleri görünüyor
- [ ] Kapsam dışı senaryo (3. hazır senaryo) uyarı veriyor ve puan üretmiyor
- [ ] İkinci tur ve çıkıştaki tur özeti çalışıyor
- [ ] Anahtar tanımsızken program anlaşılır mesajla duruyor
- [ ] Minitest paketi ağ kapalıyken yeşil
- [ ] README'deki karne gerçek bir turun çıktısı
- [ ] README'deki LLM kıyası etiketli (ders referansı ve varsa gerçek ölçüm)
- [ ] Araştırma bölümündeki "Doğrulanacaklar" maddeleri kapatıldı
- [ ] Dosyalarda ve Git geçmişinde anahtar taraması: `git log -p --all | grep -iE 'api[_-]?key|bearer|sk-'` sonuç vermiyor; `.env` commit'lenmemiş
- [ ] `.ruby-version` içeriği `3.4`, `CLAUDE.md` GitHub'da sembolik bağ olarak görünüyor
- [ ] Depo herkese açık; temiz bir klonda `ruby yenilik.rb` ve test komutu çalışıyor
- [ ] Repo linki 7 Aralık 2026 09.00'dan önce teslim edildi

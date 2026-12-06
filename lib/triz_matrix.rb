# frozen_string_literal: true

module TrizMatrix
  Option = Data.define(:id, :label, :short_label, :description)

  OTHER_OPTION = Option.new(
    id: :other,
    label: "Diğer / kapsam dışı",
    short_label: "Diğer (kapsam dışı)",
    description: "Görsel tasarım, mobil uygulama ikonu, pazarlama, metin yazarlığı veya yazılım/sistem mühendisliğiyle ilgisiz bambaşka bir konu"
  ).freeze

  NONE_OPTION = Option.new(
    id: :none,
    label: "Hiçbiri / kapsam dışı",
    short_label: "Hiçbiri",
    description: "Sunulan mühendislik çözümlerinin hiçbiri uygulanamaz, tamamen ilgisiz"
  ).freeze

  GOALS = [
    Option.new(
      id: :fraud_detection,
      label: "Dolandırıcılığı yakalama",
      short_label: "Dolandırıcılık yakalama",
      description: "Şüpheli veya sahte ödeme işlemlerini daha yüksek doğrulukla tespit etmek"
    ),
    Option.new(
      id: :payment_latency,
      label: "Ödeme yanıt süresi",
      short_label: "Ödeme yanıt süresi",
      description: "Ödeme isteğinin uçtan uca tamamlanma gecikmesini (latency) düşürmek"
    ),
    Option.new(
      id: :duplicate_prevention,
      label: "Tekrarlı ödeme önleme",
      short_label: "Tekrarlı ödeme önleme",
      description: "Aynı ödeme isteğinin ağ tekrarı veya çift tıklama ile birden fazla kez çekilmesini (idempotency) önlemek"
    ),
    Option.new(
      id: :transaction_throughput,
      label: "Saniyedeki işlem kapasitesi",
      short_label: "İşlem kapasitesi (TPS)",
      description: "Yoğun trafik veya kampanya anlarında saniyede işlenen ödeme adedini (throughput) artırmak"
    ),
    Option.new(
      id: :auditability,
      label: "Denetlenebilirlik",
      short_label: "Denetlenebilirlik",
      description: "Ödeme olaylarının izlenebilir, doğrulanabilir ve mevzuata uygun denetim kayıtlarıyla saklanmasını sağlamak"
    )
  ].map(&:freeze).freeze

  EFFECTS_BY_GOAL = {
    fraud_detection: [
      Option.new(
        id: :false_declines,
        label: "Yanlış ret ve ödemeden vazgeçme artar",
        short_label: "Yanlış ret artar",
        description: "Meşru müşteriler ek doğrulama veya sıkı kurallar nedeniyle reddedilir ya da ödemeden vazgeçer"
      ),
      Option.new(
        id: :fraud_payment_latency,
        label: "Ödeme yanıt süresi uzar",
        short_label: "Yanıt süresi uzar",
        description: "Derin risk kontrolleri ödeme onay süresini belirgin biçimde uzatır"
      ),
      Option.new(
        id: :manual_review_load,
        label: "Manuel inceleme yükü artar",
        short_label: "Manuel inceleme yükü",
        description: "Çok fazla işlem şüpheli işaretlendiği için risk analistlerinin inceleme kuyruğu büyür"
      )
    ].map(&:freeze).freeze,

    payment_latency: [
      Option.new(
        id: :narrowed_risk_coverage,
        label: "Risk kontrollerinin kapsamı daralır",
        short_label: "Risk kapsamı daralır",
        description: "Hız kazanmak için atlanan veya kısaltılan kontroller dolandırıcılık yakalama kapsamını azaltır"
      ),
      Option.new(
        id: :infra_cost_increase,
        label: "Altyapı maliyeti artar",
        short_label: "Altyapı maliyeti artar",
        description: "Düşük gecikme için ek sunucu, bellek veya donanım kaynakları maliyeti yükseltir"
      ),
      Option.new(
        id: :cache_staleness,
        label: "Önbellek bayatlığı, tutarsız bakiye",
        short_label: "Önbellek bayatlığı",
        description: "Hız için önbellekten okunan veriler güncelliğini yitirir ve bakiye/durum tutarsızlığına yol açar"
      )
    ].map(&:freeze).freeze,

    duplicate_prevention: [
      Option.new(
        id: :write_latency_increase,
        label: "Yazma gecikmesi artar",
        short_label: "Yazma gecikmesi artar",
        description: "Tekillik ve kilit kontrolleri her ödeme yazma işleminin süresini uzatır"
      ),
      Option.new(
        id: :key_store_growth,
        label: "Anahtar deposu sürekli büyür",
        short_label: "Anahtar deposu büyür",
        description: "Idempotency anahtarlarının süresiz saklanması veritabanı ve indeks boyutunu büyütür"
      ),
      Option.new(
        id: :legitimate_retries_rejected,
        label: "Meşru tekrar ödemeler reddedilir",
        short_label: "Meşru tekrar reddi",
        description: "Aşırı katı tekrar engelleme kuralları kullanıcının bilinçli yeni ödeme denemelerini yanlışlıkla engeller"
      )
    ].map(&:freeze).freeze,

    transaction_throughput: [
      Option.new(
        id: :account_order_broken,
        label: "Aynı hesaptaki işlem sırası bozulur",
        short_label: "İşlem sırası bozulur",
        description: "Paralel işleme nedeniyle aynı hesaba ait ardışık işlemler yanlış sırayla uygulanır"
      ),
      Option.new(
        id: :double_spend_risk,
        label: "Çift harcama riski doğar",
        short_label: "Çift harcama riski",
        description: "Eşzamanlı istekler aynı bakiyeyi iki kez harcama (double spend) riski oluşturur"
      ),
      Option.new(
        id: :debugging_harder,
        label: "Hata ayıklama zorlaşır",
        short_label: "Hata ayıklama zorlaşır",
        description: "Yüksek eşzamanlılık ve dağıtık bileşenler yüzünden tek bir ödemenin izini sürmek zorlaşır"
      )
    ].map(&:freeze).freeze,

    auditability: [
      Option.new(
        id: :audit_payment_latency,
        label: "Ödeme yanıt süresi uzar",
        short_label: "Yanıt süresi uzar",
        description: "Senkron denetim kayıtları ve ayrıntılı loglama ödeme isteğinin tamamlanma süresini uzatır"
      ),
      Option.new(
        id: :pii_leak_risk,
        label: "Kişisel veri sızıntısı riski artar",
        short_label: "Kişisel veri sızıntısı",
        description: "Ayrıntılı denetim kayıtları kart bilgisi veya kişisel verilerin (PII) loglara sızma riskini artırır"
      ),
      Option.new(
        id: :storage_cost_increase,
        label: "Depolama maliyeti artar",
        short_label: "Depolama maliyeti artar",
        description: "Tüm olayların uzun süre saklanması disk ve arşiv maliyetlerini yükseltir"
      )
    ].map(&:freeze).freeze
  }.freeze

  PAIRS = {
    [:fraud_detection, :false_declines] => [
      Option.new(
        id: :risk_based_step_up,
        label: "Risk bazlı ek doğrulama (#15 Dinamiklik)",
        short_label: "Risk bazlı doğrulama",
        description: "Ek doğrulamayı tüm müşterilere değil, yalnızca risk skoru yüksek işlemlere dinamik olarak uygulamak"
      ),
      Option.new(
        id: :gray_zone_review,
        label: "Gri bölgeyi incelemeye gönderme (#1 Bölümleme)",
        short_label: "Gri bölgeyi incele",
        description: "Kesin temiz ve kesin şüpheli işlemleri ayırıp yalnızca belirsiz gri bölgedeki işlemleri incelemeye almak"
      ),
      Option.new(
        id: :segment_based_threshold,
        label: "Eşiği işlem grubuna göre ayarlama (#3 Yerel kalite)",
        short_label: "Gruba göre eşik",
        description: "Tek bir sabit eşik yerine müşteri segmenti, kanal veya tutar grubuna özel risk eşiği belirlemek"
      )
    ].map(&:freeze).freeze,

    [:fraud_detection, :fraud_payment_latency] => [
      Option.new(
        id: :fast_prescore_deep_check,
        label: "Hızlı ön skor, gri bölgede derin kontrol (#1 Bölümleme)",
        short_label: "Hızlı ön skor",
        description: "Tüm işlemlerde milisaniyelik ön skor çalıştırıp ağır derin kontrolü yalnızca şüpheli gri bölgeye uygulamak"
      ),
      Option.new(
        id: :precompute_risk_features,
        label: "Risk özniteliklerini önceden hesaplama (#10 Ön etki)",
        short_label: "Öznitelik ön hesaplama",
        description: "Kullanıcı geçmişi ve hız sayaçları gibi risk özniteliklerini ödeme anından önce hazır tutmak"
      )
    ].map(&:freeze).freeze,

    [:fraud_detection, :manual_review_load] => [
      Option.new(
        id: :risk_prioritized_queue,
        label: "İnceleme kuyruğunu risk skoruna göre önceliklendirme (#3 Yerel kalite)",
        short_label: "Risk öncelikli kuyruk",
        description: "Manuel inceleme kuyruğunu geliş sırasına göre değil risk skoru ve finansal etkiye göre sıralamak"
      ),
      Option.new(
        id: :analyst_feedback_rules,
        label: "Analist kararlarını kurallara geri besleme (#23 Geri besleme)",
        short_label: "Analist geri beslemesi",
        description: "Analistlerin onay/ret kararlarını düzenli olarak kurallara ve modele geri besleyip yanlış alarmları azaltmak"
      )
    ].map(&:freeze).freeze,

    [:payment_latency, :narrowed_risk_coverage] => [
      Option.new(
        id: :fast_precheck_tiered_review,
        label: "Hızlı ön kontrol ve kademeli inceleme (#1 Bölümleme)",
        short_label: "Kademeli ön kontrol",
        description: "Kritik anlık kuralları senkron tutup ağır kontrolleri risk kademesine göre katmanlamak"
      ),
      Option.new(
        id: :precompute_common_features,
        label: "Sık kullanılan öznitelikleri önceden hesaplama (#10 Ön etki)",
        short_label: "Sık öznitelik ön hesap",
        description: "Risk kararında sık gereken hesap ve cihaz özniteliklerini işlem öncesinde hazırlayıp hızlı erişmek"
      )
    ].map(&:freeze).freeze,

    [:payment_latency, :infra_cost_increase] => [
      Option.new(
        id: :cache_hot_reads,
        label: "Sık okunan verileri önbellekleme (#10 Ön etki)",
        short_label: "Sık veriyi önbellekle",
        description: "Değişmeyen veya sık okunan kural ve hesap meta verilerini bellek içi önbellekten sunarak veritabanı yükünü düşürmek"
      ),
      Option.new(
        id: :async_heavy_queue,
        label: "Ağır işleri asenkron kuyruğa alma (#24 Aracı)",
        short_label: "Asenkron kuyruk",
        description: "Bildirim, makbuz ve analitik gibi kritik olmayan ağır işleri mesaj kuyruğuyla ödeme yolundan ayırmak"
      )
    ].map(&:freeze).freeze,

    [:payment_latency, :cache_staleness] => [
      Option.new(
        id: :bypass_cache_critical_reads,
        label: "Kritik okumada önbelleği atlama (#3 Yerel kalite)",
        short_label: "Kritikte önbellek atla",
        description: "Bakiye düşümü gibi kritik doğrulamalarda doğrudan ana kaynaktan okuyup diğer okumalarda önbellek kullanmak"
      ),
      Option.new(
        id: :event_driven_invalidation,
        label: "Olay tabanlı önbellek geçersizleştirme (#23 Geri besleme)",
        short_label: "Olay tabanlı temizleme",
        description: "Bakiye veya hesap durumu değiştiğinde üretilen olayla ilgili önbellek kaydını anında geçersiz kılmak"
      )
    ].map(&:freeze).freeze,

    [:duplicate_prevention, :write_latency_increase] => [
      Option.new(
        id: :atomic_idempotency_key,
        label: "İşlem anahtarı ile atomik benzersizlik kontrolü (#10 Ön etki)",
        short_label: "Atomik anahtar kontrolü",
        description: "Tekil indeks veya atomik kayıt ile ayrı kilit/okuma turu yapmadan tekrarlı isteği tek adımda engellemek"
      ),
      Option.new(
        id: :return_stored_result,
        label: "Tekrar gelen isteğe saklanan sonucu döndürme (#20 Faydalı eylemin sürekliliği)",
        short_label: "Saklanan sonucu dön",
        description: "Aynı işlem anahtarıyla gelen tekrarda işlemi baştan çalıştırmadan ilk işlemin saklanan yanıtını döndürmek"
      )
    ].map(&:freeze).freeze,

    [:duplicate_prevention, :key_store_growth] => [
      Option.new(
        id: :idempotency_key_ttl,
        label: "Anahtarlara saklama süresi (TTL) koyma (#34 Atma ve yenileme)",
        short_label: "Anahtar TTL koyma",
        description: "Tekrar penceresi dolan idempotency anahtarlarını belirli bir süre (TTL) sonunda otomatik silmek"
      ),
      Option.new(
        id: :time_partition_key_table,
        label: "Anahtar tablosunu zamana göre bölümleme (#1 Bölümleme)",
        short_label: "Zamana göre bölümle",
        description: "Idempotency tablosunu gün/hafta bazlı bölümlere ayırıp eski bölümleri tek adımda düşürmek"
      )
    ].map(&:freeze).freeze,

    [:duplicate_prevention, :legitimate_retries_rejected] => [
      Option.new(
        id: :client_per_txn_key,
        label: "Anahtarı istemcide işlem başına üretme (#10 Ön etki)",
        short_label: "İşlem başına anahtar",
        description: "Her yeni kullanıcı ödeme niyeti için istemcide yeni bir benzersiz anahtar üretip yalnızca ağ tekrarında aynı anahtarı kullanmak"
      ),
      Option.new(
        id: :key_and_payload_hash_check,
        label: "Anahtar ile istek gövdesi özetini birlikte kontrol etme (#3 Yerel kalite)",
        short_label: "Anahtar + gövde özeti",
        description: "Aynı anahtar farklı tutar veya alıcıyla gelirse çakışmayı ayırt etmek için gövde özetini (hash) de doğrulamak"
      )
    ].map(&:freeze).freeze,

    [:transaction_throughput, :account_order_broken] => [
      Option.new(
        id: :account_partition_ordering,
        label: "Hesap bazında bölümleme ve sıralama (#1 Bölümleme)",
        short_label: "Hesap bazlı bölümleme",
        description: "Aynı hesaba ait işlemleri aynı kuyruk bölümüne (partition) yönlendirip hesap içi sırayı korumak"
      ),
      Option.new(
        id: :parallel_independent_accounts,
        label: "Bağımsız hesapları paralel işleme (#7 İç içe yerleştirme)",
        short_label: "Bağımsız hesap paralel",
        description: "Farklı hesapların işlemlerini birbirini bloke etmeden paralel işleyip kapasiteyi ölçeklemek"
      )
    ].map(&:freeze).freeze,

    [:transaction_throughput, :double_spend_risk] => [
      Option.new(
        id: :optimistic_version_locking,
        label: "Sürüm kontrolüyle iyimser eşzamanlılık (#11 Önceden tedbir)",
        short_label: "İyimser sürüm kilidi",
        description: "Hesap sürüm numarasıyla (optimistic locking) eşzamanlı çakışmayı yakalayıp çift harcamayı engellemek"
      ),
      Option.new(
        id: :single_atomic_debit,
        label: "Bakiye düşümünü tek atomik işlemde yapma (#5 Birleştirme)",
        short_label: "Tek atomik bakiye düş",
        description: "Bakiye kontrolü ve düşümünü ayrı adımlar yerine tek bir koşullu atomik güncellemede birleştirmek"
      )
    ].map(&:freeze).freeze,

    [:transaction_throughput, :debugging_harder] => [
      Option.new(
        id: :correlation_id_tracing,
        label: "Korelasyon kimliğiyle dağıtık izleme (#24 Aracı)",
        short_label: "Korelasyon izleme",
        description: "Her ödeme isteğine uçtan uca taşınan bir korelasyon kimliği ekleyip servisler arası akışı tek izde toplamak"
      ),
      Option.new(
        id: :structured_logging,
        label: "Yapılandırılmış loglama (#2 Ayırma)",
        short_label: "Yapılandırılmış log",
        description: "Serbest metin yerine alanları ayrılmış JSON loglar üreterek yüksek trafikte hızlı filtreleme ve arama sağlamak"
      )
    ].map(&:freeze).freeze,

    [:auditability, :audit_payment_latency] => [
      Option.new(
        id: :transactional_outbox,
        label: "Transactional outbox ile olayı işlemle birlikte kaydetme (#10 Ön etki)",
        short_label: "Transactional outbox",
        description: "Denetim olayını ödeme işlemiyle aynı yerel işlemde outbox tablosuna yazıp dış iletimi arka planda yapmak"
      ),
      Option.new(
        id: :background_detailed_report,
        label: "Ayrıntılı raporu arka planda hazırlama (#24 Aracı)",
        short_label: "Arka planda rapor",
        description: "Ödeme yolunda yalnızca temel olayı kaydedip zenginleştirilmiş denetim raporlarını asenkron üretmek"
      )
    ].map(&:freeze).freeze,

    [:auditability, :pii_leak_risk] => [
      Option.new(
        id: :log_masking_tokenization,
        label: "Loglarda maskeleme ve tokenizasyon (#2 Ayırma)",
        short_label: "Maskeleme/tokenizasyon",
        description: "Kart numarası ve kişisel verileri denetim kayıtlarına yazmadan önce maskelemek veya token ile değiştirmek"
      ),
      Option.new(
        id: :rbac_audit_logs,
        label: "Denetim kayıtlarına rol bazlı erişim (#3 Yerel kalite)",
        short_label: "Rol bazlı erişim",
        description: "Hassas denetim kayıtlarını yalnızca yetkili rollere ve en az ayrıcalık ilkesiyle açmak"
      )
    ].map(&:freeze).freeze,

    [:auditability, :storage_cost_increase] => [
      Option.new(
        id: :hot_cold_tiering,
        label: "Sıcak ve soğuk katman ayrımı (#1 Bölümleme)",
        short_label: "Sıcak/soğuk katman",
        description: "Güncel kayıtları hızlı sıcak depoda, eski kayıtları düşük maliyetli soğuk depoda tutmak"
      ),
      Option.new(
        id: :retention_policy_archiving,
        label: "Yasal saklama süresine göre arşivleme (#34 Atma ve yenileme)",
        short_label: "Yasal süre arşivleme",
        description: "Saklama süresi dolan kayıtları mevzuat kurallarına göre sıkıştırıp arşivlemek veya güvenle temizlemek"
      )
    ].map(&:freeze).freeze
  }.freeze

  def self.goal_options
    GOALS + [OTHER_OPTION]
  end

  def self.effect_options(goal_id)
    EFFECTS_BY_GOAL.fetch(goal_id) + [OTHER_OPTION]
  end

  def self.solution_options(goal_id, effect_id)
    PAIRS.fetch([goal_id, effect_id]) + [NONE_OPTION]
  end

  def self.find_option(options, id)
    options.find { |opt| opt.id == id } || raise(KeyError, "Bilinmeyen seçenek kimliği: #{id}")
  end

  def self.fail_closed_id?(id)
    id == :other || id == :none
  end
end

# frozen_string_literal: true

module Scenarios
  Scenario = Data.define(:id, :title, :intent, :out_of_scope)

  ALL = [
    Scenario.new(
      id: 1,
      title: "Herkese ek doğrulama",
      intent: "Şüpheli işlemleri daha iyi yakalamak için tüm müşterilere ek doğrulama uyguluyoruz, ancak meşru müşterilerin ödeme tamamlama oranı düşüyor.",
      out_of_scope: false
    ),
    Scenario.new(
      id: 2,
      title: "Kampanya gününde işlem kapasitesi",
      intent: "Büyük kampanya gününde saniyedeki ödeme işlem kapasitesini artırmak istiyoruz, ancak eşzamanlı isteklerde çift harcama riski doğuyor.",
      out_of_scope: false
    ),
    Scenario.new(
      id: 3,
      title: "Ödeme dışı niyet (fail-closed demosu)",
      intent: "Mobil uygulamamın ikon tasarımını yenilemek istiyorum.",
      out_of_scope: true
    )
  ].map(&:freeze).freeze

  def self.fetch(index)
    ALL.fetch(index)
  end
end

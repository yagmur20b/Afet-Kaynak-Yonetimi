-- =====================================================================
-- BLM3001 Proje 7 - Afet Kaynak Yönetim Sistemi
-- 03) Final Raporu Soru 8: İleri seviye 5 SQL sorgusu
-- Her sorgu en az üç tabloyu JOIN ile birleştirir, aggregate fonksiyon
-- (COUNT, SUM, AVG, MIN, MAX) içerir ve GROUP BY + HAVING kullanır.
-- Beklenen sonuçlar 01_tablolar_ve_veri.sql ile yüklenen ilk veriye göredir.
-- Not: Arayüzdeki "Rapor sorguları" sayfası bu dosyayı okur; "-- #SORGU" ve
-- "-- Amaç:" satırlarının biçimini değiştirmeyin.
-- =====================================================================
USE AfetKaynakYonetimi;
GO

-- #SORGU 1 | Afet ve kaynak türüne göre yapılan dağıtımlar
-- Amaç: Her afette, her kaynak türünden kaç dağıtım yapıldığını, kaç bölgeye ulaşıldığını
-- Amaç: ve toplam dağıtılan miktarı gösterir. HAVING ile toplamı 100 birimin altında kalan
-- Amaç: küçük dağıtımlar elenir. (5 tablo: Dagitim, Ihtiyac, Bolge, Afet, KaynakTuru)
SELECT a.afet_adi,
       k.kaynak_adi,
       k.birim,
       COUNT(d.dagitim_id)        AS dagitim_sayisi,
       COUNT(DISTINCT b.bolge_id) AS ulasilan_bolge,
       SUM(d.miktar)              AS toplam_dagitilan,
       MAX(d.dagitim_tarihi)      AS son_dagitim
FROM Dagitim d
JOIN Ihtiyac i    ON i.ihtiyac_id = d.ihtiyac_id
JOIN Bolge b      ON b.bolge_id = i.bolge_id
JOIN Afet a       ON a.afet_id = b.afet_id
JOIN KaynakTuru k ON k.kaynak_turu_id = i.kaynak_turu_id
GROUP BY a.afet_adi, k.kaynak_adi, k.birim
HAVING SUM(d.miktar) >= 100
ORDER BY a.afet_adi, toplam_dagitilan DESC;
GO
-- Beklenen: 5 satır (Kahramanmaraş Depremi: İçme Suyu 25000, Gıda Kolisi 500, Tıbbi Malzeme 300,
-- Çadır 200, Battaniye 150). Jeneratör (15) ve Elazığ çadır (80) HAVING ile elenir.

-- #SORGU 2 | İhtiyaçlarının yarısı bile karşılanmamış bölgeler
-- Amaç: Her bölgenin ihtiyaç kalemlerinin ortalama karşılanma yüzdesini hesaplar ve ortalaması
-- Amaç: %50'nin altında kalan bölgeleri listeler. Yüzde, her kalem için ayrı hesaplandığı için
-- Amaç: farklı birimler (adet, litre) birbirine karışmaz. (4 tablo: Bolge, Afet, Ihtiyac, Dagitim)
SELECT b.il,
       b.ilce,
       a.afet_adi,
       b.onem_duzeyi,
       COUNT(i.ihtiyac_id) AS ihtiyac_kalemi,
       SUM(CASE WHEN COALESCE(d.toplam, 0) < i.gereken_miktar THEN 1 ELSE 0 END) AS eksik_kalem,
       CAST(AVG(100.0 * COALESCE(d.toplam, 0) / i.gereken_miktar) AS DECIMAL(5, 1)) AS ort_karsilanma_yuzdesi
FROM Bolge b
JOIN Afet a    ON a.afet_id = b.afet_id
JOIN Ihtiyac i ON i.bolge_id = b.bolge_id
LEFT JOIN (SELECT ihtiyac_id, SUM(miktar) AS toplam
             FROM Dagitim
            GROUP BY ihtiyac_id) d ON d.ihtiyac_id = i.ihtiyac_id
GROUP BY b.bolge_id, b.il, b.ilce, a.afet_adi, b.onem_duzeyi
HAVING AVG(100.0 * COALESCE(d.toplam, 0) / i.gereken_miktar) < 50
ORDER BY ort_karsilanma_yuzdesi, b.onem_duzeyi DESC;
GO
-- Beklenen: 4 satır - Kastamonu/Bozkurt 0.0, Adıyaman/Merkez 25.0, Elazığ/Sivrice 26.7,
-- Kahramanmaraş/Merkez 37.5. Hatay (52.8) ve Malatya (75.0) elenir.

-- #SORGU 3 | Birden fazla bölgeye ulaşan bağışçılar
-- Amaç: Her bağışçının kaç bağışının dağıtıldığını, kaç dağıtım kaydı oluştuğunu, toplam kaç
-- Amaç: farklı bölgeye ulaştığını ve ilk/son dağıtım tarihini gösterir. HAVING ile en az iki
-- Amaç: farklı bölgeye ulaşan bağışçılar seçilir. (5 tablo: Bagisci, Bagis, Dagitim, Ihtiyac, Bolge)
SELECT s.ad                        AS bagisci,
       s.bagisci_turu,
       COUNT(DISTINCT bg.bagis_id) AS dagitilan_bagis,
       COUNT(d.dagitim_id)         AS dagitim_sayisi,
       COUNT(DISTINCT b.bolge_id)  AS ulasilan_bolge,
       COUNT(DISTINCT b.il)        AS ulasilan_il,
       MIN(d.dagitim_tarihi)       AS ilk_dagitim,
       MAX(d.dagitim_tarihi)       AS son_dagitim
FROM Bagisci s
JOIN Bagis bg  ON bg.bagisci_id = s.bagisci_id
JOIN Dagitim d ON d.bagis_id = bg.bagis_id
JOIN Ihtiyac i ON i.ihtiyac_id = d.ihtiyac_id
JOIN Bolge b   ON b.bolge_id = i.bolge_id
GROUP BY s.bagisci_id, s.ad, s.bagisci_turu
HAVING COUNT(DISTINCT b.bolge_id) >= 2
ORDER BY ulasilan_bolge DESC, s.ad;
GO
-- Beklenen: 2 satır - Umut Lojistik Ltd. (3 bağış, 3 bölge, 3 il) ve
-- Yeşil Vadi Gıda A.Ş. (2 bağış, 3 dağıtım, 2 bölge).

-- #SORGU 4 | Afet bazında gönüllü görevlendirme istatistikleri
-- Amaç: Her afette görev alan farklı gönüllü sayısını, görevlendirme sayısını, farklı uzmanlık
-- Amaç: sayısını ve ortalama görev süresini (gün) hesaplar. HAVING ile en az iki gönüllünün
-- Amaç: görev aldığı afetler listelenir. (4 tablo: Afet, Bolge, Gorevlendirme, Gonullu)
SELECT a.afet_adi,
       a.afet_turu,
       COUNT(DISTINCT gn.gonullu_id) AS gonullu_sayisi,
       COUNT(*)                      AS gorevlendirme_sayisi,
       COUNT(DISTINCT gn.uzmanlik)   AS uzmanlik_cesidi,
       CAST(AVG(1.0 * DATEDIFF(DAY, g.baslangic_tarihi,
                               COALESCE(g.bitis_tarihi, CAST(GETDATE() AS DATE)))) AS DECIMAL(6, 1))
                                     AS ort_gorev_gunu
FROM Afet a
JOIN Bolge b          ON b.afet_id = a.afet_id
JOIN Gorevlendirme g  ON g.bolge_id = b.bolge_id
JOIN Gonullu gn       ON gn.gonullu_id = g.gonullu_id
GROUP BY a.afet_id, a.afet_adi, a.afet_turu
HAVING COUNT(DISTINCT gn.gonullu_id) >= 2
ORDER BY gonullu_sayisi DESC;
GO
-- Beklenen: 2 satır - Kahramanmaraş Depremi (4 gönüllü, 7 görev, 4 uzmanlık, ort. 15.0 gün) ve
-- Elazığ Depremi (3 gönüllü, 3 görev, 3 uzmanlık, ort. 10.7 gün). Karadeniz Sel Felaketi (1 gönüllü) elenir.

-- #SORGU 5 | Depoların hizmet verdiği bölgelerdeki eksik kaynak
-- Amaç: Her deponun, hizmet verdiği bölgelerde sakladığı kaynak türünden toplam ne kadar eksik
-- Amaç: olduğunu (sevk edilmesi gereken miktar) ve en yüksek ihtiyaç önceliğini gösterir.
-- Amaç: HAVING ile eksiği kalmamış depolar elenir. (5 tablo: Depo, KaynakTuru, BolgeDepo, Ihtiyac, Dagitim)
SELECT dp.depo_adi,
       k.kaynak_adi,
       k.birim,
       COUNT(DISTINCT bd.bolge_id)                    AS ihtiyacli_bolge,
       SUM(i.gereken_miktar - COALESCE(d.toplam, 0)) AS toplam_eksik,
       MAX(i.oncelik)                                 AS en_yuksek_oncelik
FROM Depo dp
JOIN KaynakTuru k ON k.kaynak_turu_id = dp.kaynak_turu_id
JOIN BolgeDepo bd ON bd.depo_id = dp.depo_id
JOIN Ihtiyac i    ON i.bolge_id = bd.bolge_id AND i.kaynak_turu_id = dp.kaynak_turu_id
LEFT JOIN (SELECT ihtiyac_id, SUM(miktar) AS toplam
             FROM Dagitim
            GROUP BY ihtiyac_id) d ON d.ihtiyac_id = i.ihtiyac_id
GROUP BY dp.depo_id, dp.depo_adi, k.kaynak_adi, k.birim
HAVING SUM(i.gereken_miktar - COALESCE(d.toplam, 0)) > 0
ORDER BY en_yuksek_oncelik DESC, toplam_eksik DESC;
GO
-- Beklenen: 4 satır - Merkez Su Deposu 35000 litre (2 bölge), Merkez Çadır Deposu 1670 adet (3 bölge),
-- Merkez Battaniye Deposu 150 adet, Merkez Gıda Deposu 100 koli.

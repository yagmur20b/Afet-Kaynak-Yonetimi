-- =====================================================================
-- BLM3001 Proje 7 - Afet Kaynak Yönetim Sistemi
-- 02) View'lar, fonksiyon, trigger'lar ve saklı yordamlar
-- Önce 01_tablolar_ve_veri.sql çalıştırılmış olmalıdır.
-- Dosyanın tamamını seçip F5 ile çalıştırın (tekrar çalıştırılabilir).
-- =====================================================================
USE AfetKaynakYonetimi;
GO

-- Eski sürümdeki sp_ önekli yordamlar (sp_ öneki sistem yordamlarına ayrılmıştır;
-- SQL Server bu adları önce master veri tabanında arar) kaldırılır.
DROP PROCEDURE IF EXISTS sp_BagisEkle, sp_IhtiyacEkle, sp_DagitimEkle;
GO

-- =====================================================================
-- 1) VIEW'LAR
-- =====================================================================

-- Her ihtiyaç için: gereken, karşılanan ve eksik miktar.
-- Dağıtımlar önce ihtiyaç bazında toplanır (alt sorgu), sonra birleştirilir;
-- böylece dış sorguda uzun bir GROUP BY listesine gerek kalmaz.
CREATE OR ALTER VIEW vw_EksikKaynak AS
SELECT i.ihtiyac_id,
       b.bolge_id, b.il, b.ilce, b.onem_duzeyi,
       k.kaynak_turu_id, k.kaynak_adi, k.birim,
       i.gereken_miktar,
       COALESCE(d.toplam, 0)                    AS karsilanan,
       i.gereken_miktar - COALESCE(d.toplam, 0) AS eksik,
       i.oncelik,
       i.talep_tarihi
FROM Ihtiyac i
JOIN Bolge b      ON b.bolge_id = i.bolge_id
JOIN KaynakTuru k ON k.kaynak_turu_id = i.kaynak_turu_id
LEFT JOIN (SELECT ihtiyac_id, SUM(miktar) AS toplam
             FROM Dagitim
            GROUP BY ihtiyac_id) d ON d.ihtiyac_id = i.ihtiyac_id;
GO

-- Her bağış için: bağışlanan, dağıtılan ve kalan miktar
CREATE OR ALTER VIEW vw_BagisKalan AS
SELECT bg.bagis_id,
       s.bagisci_id, s.ad AS bagisci_adi,
       k.kaynak_turu_id, k.kaynak_adi, k.birim,
       bg.miktar,
       COALESCE(d.toplam, 0)             AS dagitilan,
       bg.miktar - COALESCE(d.toplam, 0) AS kalan,
       bg.bagis_tarihi
FROM Bagis bg
JOIN Bagisci s    ON s.bagisci_id = bg.bagisci_id
JOIN KaynakTuru k ON k.kaynak_turu_id = bg.kaynak_turu_id
LEFT JOIN (SELECT bagis_id, SUM(miktar) AS toplam
             FROM Dagitim
            GROUP BY bagis_id) d ON d.bagis_id = bg.bagis_id;
GO

-- Bölge bazlı özet (Ara Rapor 1'de planlanan "bölge bazlı eksik kaynak" view'ı):
-- ihtiyaç sayısı, ortalama karşılanma yüzdesi, görev alan gönüllü ve hizmet veren depo sayısı.
CREATE OR ALTER VIEW vw_BolgeOzet AS
SELECT b.bolge_id, a.afet_adi, b.il, b.ilce, b.etkilenen_nufus, b.onem_duzeyi,
       COALESCE(e.ihtiyac_sayisi, 0) AS ihtiyac_sayisi,
       COALESCE(e.eksik_kalem, 0)    AS eksik_kalem,
       CAST(e.ort_yuzde AS DECIMAL(5, 1)) AS karsilanma_yuzdesi,
       (SELECT COUNT(*) FROM Gorevlendirme g WHERE g.bolge_id = b.bolge_id) AS gonullu_sayisi,
       (SELECT COUNT(*) FROM BolgeDepo bd   WHERE bd.bolge_id = b.bolge_id) AS depo_sayisi
FROM Bolge b
JOIN Afet a ON a.afet_id = b.afet_id
LEFT JOIN (SELECT bolge_id,
                  COUNT(*)                                 AS ihtiyac_sayisi,
                  SUM(CASE WHEN eksik > 0 THEN 1 ELSE 0 END) AS eksik_kalem,
                  -- Yüzde kalem bazında hesaplanıp ortalanır; böylece farklı birimler
                  -- (adet, litre, koli) birbirine toplanmaz.
                  AVG(100.0 * karsilanan / gereken_miktar) AS ort_yuzde
             FROM vw_EksikKaynak
            GROUP BY bolge_id) e ON e.bolge_id = b.bolge_id;
GO

-- =====================================================================
-- 2) EŞLEŞTİRME FONKSİYONU
-- Bir bağışın kalan miktarını, aynı türdeki eksik ihtiyaçlara skor sırasıyla paylaştırır.
--   skor = ihtiyaç önceliği (1-5) x bölge önem düzeyi (1-5)  -> 1..25
-- Eşitlikte eksik miktarı büyük olan, sonra eski talep öne alınır.
-- Kümülatif toplam (SUM ... OVER) ile her ihtiyaca düşen miktar tek sorguda hesaplanır.
-- =====================================================================
CREATE OR ALTER FUNCTION fn_DagitimPlani (@bagis_id INT)
RETURNS TABLE
AS
RETURN
WITH aday AS (
    SELECT e.ihtiyac_id, e.bolge_id, e.il, e.ilce, e.kaynak_adi, e.birim,
           e.eksik, e.oncelik, e.onem_duzeyi,
           e.oncelik * e.onem_duzeyi AS skor,
           bk.kalan,
           SUM(e.eksik) OVER (ORDER BY e.oncelik * e.onem_duzeyi DESC, e.eksik DESC,
                                       e.talep_tarihi, e.ihtiyac_id
                              ROWS UNBOUNDED PRECEDING) AS kumulatif
    FROM vw_BagisKalan bk
    JOIN vw_EksikKaynak e ON e.kaynak_turu_id = bk.kaynak_turu_id
    WHERE bk.bagis_id = @bagis_id AND bk.kalan > 0 AND e.eksik > 0
)
SELECT ihtiyac_id, bolge_id, il, ilce, kaynak_adi, birim, eksik, oncelik, onem_duzeyi, skor,
       CASE WHEN kumulatif <= kalan THEN eksik
            ELSE kalan - (kumulatif - eksik) END AS onerilen_miktar
FROM aday
WHERE kumulatif - eksik < kalan;   -- bağış bittiyse sonraki ihtiyaçlara pay kalmaz
GO

-- =====================================================================
-- 3) TRIGGER'LAR
-- =====================================================================

-- Dağıtım kuralları:
--  a) Bağış ve ihtiyacın kaynak türü aynı olmalı
--  b) Bir bağıştan dağıtılan toplam, bağış miktarını aşamaz
--  c) Bir ihtiyaca dağıtılan toplam, gereken miktarı aşamaz
CREATE OR ALTER TRIGGER trg_Dagitim_Kontrol
ON Dagitim
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM inserted x
               JOIN Bagis b   ON b.bagis_id = x.bagis_id
               JOIN Ihtiyac t ON t.ihtiyac_id = x.ihtiyac_id
               WHERE b.kaynak_turu_id <> t.kaynak_turu_id)
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50001, N'Bağış ve ihtiyacın kaynak türü aynı olmalıdır.', 1;
    END;

    IF EXISTS (SELECT 1
               FROM Bagis b
               JOIN (SELECT bagis_id, SUM(miktar) AS toplam
                       FROM Dagitim
                      WHERE bagis_id IN (SELECT bagis_id FROM inserted)
                      GROUP BY bagis_id) d ON d.bagis_id = b.bagis_id
               WHERE d.toplam > b.miktar)
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50002, N'Dağıtılan miktar bağışın kalan miktarını aşıyor.', 1;
    END;

    IF EXISTS (SELECT 1
               FROM Ihtiyac t
               JOIN (SELECT ihtiyac_id, SUM(miktar) AS toplam
                       FROM Dagitim
                      WHERE ihtiyac_id IN (SELECT ihtiyac_id FROM inserted)
                      GROUP BY ihtiyac_id) d ON d.ihtiyac_id = t.ihtiyac_id
               WHERE d.toplam > t.gereken_miktar)
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50003, N'Dağıtılan miktar ihtiyacın eksik miktarını aşıyor.', 1;
    END;
END;
GO

-- Aynı kurallar bağış tarafında: dağıtımı yapılmış bir bağışın miktarı dağıtılanın altına
-- düşürülemez ve kaynak türü değiştirilemez (yoksa trg_Dagitim_Kontrol atlatılmış olurdu).
CREATE OR ALTER TRIGGER trg_Bagis_Guncelleme
ON Bagis
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(miktar) AND NOT UPDATE(kaynak_turu_id) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted x
               JOIN deleted o ON o.bagis_id = x.bagis_id
               WHERE x.kaynak_turu_id <> o.kaynak_turu_id
                 AND EXISTS (SELECT 1 FROM Dagitim d WHERE d.bagis_id = x.bagis_id))
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50005, N'Dağıtımı yapılmış bir bağışın kaynak türü değiştirilemez.', 1;
    END;

    IF EXISTS (SELECT 1
               FROM inserted x
               JOIN (SELECT bagis_id, SUM(miktar) AS toplam FROM Dagitim GROUP BY bagis_id) d
                 ON d.bagis_id = x.bagis_id
               WHERE x.miktar < d.toplam)
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50006, N'Bağış miktarı, bu bağıştan dağıtılmış miktarın altına düşürülemez.', 1;
    END;
END;
GO

-- Aynı kurallar ihtiyaç tarafında
CREATE OR ALTER TRIGGER trg_Ihtiyac_Guncelleme
ON Ihtiyac
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(gereken_miktar) AND NOT UPDATE(kaynak_turu_id) RETURN;

    IF EXISTS (SELECT 1
               FROM inserted x
               JOIN deleted o ON o.ihtiyac_id = x.ihtiyac_id
               WHERE x.kaynak_turu_id <> o.kaynak_turu_id
                 AND EXISTS (SELECT 1 FROM Dagitim d WHERE d.ihtiyac_id = x.ihtiyac_id))
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50007, N'Dağıtım yapılmış bir ihtiyacın kaynak türü değiştirilemez.', 1;
    END;

    IF EXISTS (SELECT 1
               FROM inserted x
               JOIN (SELECT ihtiyac_id, SUM(miktar) AS toplam FROM Dagitim GROUP BY ihtiyac_id) d
                 ON d.ihtiyac_id = x.ihtiyac_id
               WHERE x.gereken_miktar < d.toplam)
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50008, N'Gereken miktar, bu ihtiyaca dağıtılmış miktarın altına düşürülemez.', 1;
    END;
END;
GO

-- BCNF notundaki kural (Ara Rapor 1 - Örnek 5): bir bölgeye aynı türdeki kaynak için
-- yalnızca bir depo atanabilir. (bolge_id, kaynak_turu_id) -> depo_id bağımlılığını korur.
CREATE OR ALTER TRIGGER trg_BolgeDepo_Kontrol
ON BolgeDepo
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM BolgeDepo bd
               JOIN Depo d ON d.depo_id = bd.depo_id
               WHERE bd.bolge_id IN (SELECT bolge_id FROM inserted)
               GROUP BY bd.bolge_id, d.kaynak_turu_id
               HAVING COUNT(*) > 1)
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50004, N'Bir bölgeye aynı türdeki kaynak için yalnızca bir depo atanabilir.', 1;
    END;
END;
GO

-- Aynı kural depo tarafında: deponun kaynak türü değişirse hizmet verdiği bir bölgede
-- aynı türden iki depo oluşabilir; bu durum da engellenir.
CREATE OR ALTER TRIGGER trg_Depo_Guncelleme
ON Depo
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(kaynak_turu_id) RETURN;

    IF EXISTS (SELECT 1
               FROM BolgeDepo bd
               JOIN Depo d ON d.depo_id = bd.depo_id
               WHERE bd.bolge_id IN (SELECT bd2.bolge_id FROM BolgeDepo bd2
                                      WHERE bd2.depo_id IN (SELECT depo_id FROM inserted))
               GROUP BY bd.bolge_id, d.kaynak_turu_id
               HAVING COUNT(*) > 1)
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50004, N'Bir bölgeye aynı türdeki kaynak için yalnızca bir depo atanabilir.', 1;
    END;
END;
GO

-- =====================================================================
-- 4) SAKLI YORDAMLAR (STORED PROCEDURE)
-- Tablolarda IDENTITY olmadığı için yeni kimlik MAX+1 ile üretilir;
-- UPDLOCK, HOLDLOCK aynı anda iki kullanıcının aynı kimliği almasını engeller.
-- =====================================================================

CREATE OR ALTER PROCEDURE usp_BagisEkle
    @bagisci_id INT, @kaynak_turu_id INT, @miktar INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        DECLARE @id INT = (SELECT ISNULL(MAX(bagis_id), 0) + 1 FROM Bagis WITH (UPDLOCK, HOLDLOCK));
        INSERT INTO Bagis (bagis_id, bagisci_id, kaynak_turu_id, miktar, bagis_tarihi)
        VALUES (@id, @bagisci_id, @kaynak_turu_id, @miktar, CAST(GETDATE() AS DATE));
        COMMIT;
        SELECT @id AS yeni_id;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE usp_IhtiyacEkle
    @bolge_id INT, @kaynak_turu_id INT, @gereken_miktar INT, @oncelik INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        DECLARE @id INT = (SELECT ISNULL(MAX(ihtiyac_id), 0) + 1 FROM Ihtiyac WITH (UPDLOCK, HOLDLOCK));
        INSERT INTO Ihtiyac (ihtiyac_id, bolge_id, kaynak_turu_id, gereken_miktar, oncelik, talep_tarihi)
        VALUES (@id, @bolge_id, @kaynak_turu_id, @gereken_miktar, @oncelik, CAST(GETDATE() AS DATE));
        COMMIT;
        SELECT @id AS yeni_id;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

-- Tek dağıtım kaydı ekler; kural ihlallerini trg_Dagitim_Kontrol yakalar.
CREATE OR ALTER PROCEDURE usp_DagitimEkle
    @bagis_id INT, @ihtiyac_id INT, @miktar INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        DECLARE @id INT = (SELECT ISNULL(MAX(dagitim_id), 0) + 1 FROM Dagitim WITH (UPDLOCK, HOLDLOCK));
        INSERT INTO Dagitim (dagitim_id, bagis_id, ihtiyac_id, miktar, dagitim_tarihi)
        VALUES (@id, @bagis_id, @ihtiyac_id, @miktar, CAST(GETDATE() AS DATE));
        COMMIT;
        SELECT @id AS yeni_id;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

-- Bir bağış için skorlu eşleştirme önerisi (Ara Rapor 1'de planlanan yordam).
-- Veriyi değiştirmez; yalnızca hangi ihtiyaca ne kadar gönderilmesi gerektiğini listeler.
CREATE OR ALTER PROCEDURE usp_BagisEslestir
    @bagis_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Bagis WHERE bagis_id = @bagis_id)
        THROW 50010, N'Bağış bulunamadı.', 1;

    SELECT ihtiyac_id, il, ilce, kaynak_adi, birim, eksik, oncelik, onem_duzeyi, skor, onerilen_miktar
    FROM fn_DagitimPlani(@bagis_id)
    ORDER BY skor DESC, eksik DESC, ihtiyac_id;
END;
GO

-- Önerilen planı tek bir TRANSACTION içinde uygular: ya tüm dağıtım satırları eklenir
-- ya da hiçbiri (herhangi bir satırda trigger hata verirse tamamı geri alınır).
CREATE OR ALTER PROCEDURE usp_OtomatikDagit
    @bagis_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;

        -- Aynı bağış için eşzamanlı iki otomatik dağıtımı engeller
        IF NOT EXISTS (SELECT 1 FROM Bagis WITH (UPDLOCK, HOLDLOCK) WHERE bagis_id = @bagis_id)
            THROW 50010, N'Bağış bulunamadı.', 1;

        DECLARE @baslangic INT = (SELECT ISNULL(MAX(dagitim_id), 0) FROM Dagitim WITH (UPDLOCK, HOLDLOCK));

        INSERT INTO Dagitim (dagitim_id, bagis_id, ihtiyac_id, miktar, dagitim_tarihi)
        SELECT @baslangic + ROW_NUMBER() OVER (ORDER BY skor DESC, eksik DESC, ihtiyac_id),
               @bagis_id, ihtiyac_id, onerilen_miktar, CAST(GETDATE() AS DATE)
        FROM fn_DagitimPlani(@bagis_id);

        DECLARE @adet INT = @@ROWCOUNT;
        IF @adet = 0
            THROW 50011, N'Bu bağış için dağıtılabilecek eksik ihtiyaç veya kalan miktar yok.', 1;

        COMMIT;
        SELECT @adet AS eklenen_dagitim;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

-- =====================================================================
-- 5) HIZLI TEST (isteğe bağlı; satırları tek tek seçip çalıştırın)
-- =====================================================================
-- SELECT * FROM vw_EksikKaynak ORDER BY oncelik DESC, eksik DESC;
-- SELECT * FROM vw_BagisKalan;
-- SELECT * FROM vw_BolgeOzet ORDER BY onem_duzeyi DESC;
-- EXEC usp_BagisEslestir @bagis_id = 10;   -- Gıda bağışı (150 koli): Hatay 100 (skor 20) + Kastamonu 50 (skor 16)
-- Aşağıdakileri sırayla, tek tek çalıştırın:
-- EXEC usp_DagitimEkle @bagis_id = 10, @ihtiyac_id = 11, @miktar = 120;   -- HATA 50003: Kastamonu gıda ihtiyacının eksiği 100
-- EXEC usp_DagitimEkle @bagis_id = 10, @ihtiyac_id = 11, @miktar = 100;   -- BAŞARILI
-- EXEC usp_DagitimEkle @bagis_id = 10, @ihtiyac_id = 4,  @miktar = 90;    -- HATA 50002: bağışta yalnızca 50 kalmıştır
-- EXEC usp_DagitimEkle @bagis_id = 4,  @ihtiyac_id = 2,  @miktar = 10;    -- HATA 50001: çadır bağışı su ihtiyacına gönderilemez
-- UPDATE Bagis SET miktar = 100 WHERE bagis_id = 1;                       -- HATA 50006: 500 dağıtılmış

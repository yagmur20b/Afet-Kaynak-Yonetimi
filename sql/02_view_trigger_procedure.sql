-- BLM3001 Proje 7 - Afet Kaynak Yönetim Sistemi
-- SQL Server (T-SQL). Önce proje7_veritabani_mssql.sql çalıştırılmış olmalıdır.
-- Bu dosyayı SSMS'te açıp tamamını seçin ve F5 ile çalıştırın.

USE AfetKaynak;
GO

-- =====================================================================
-- 1) VIEW'LAR
-- =====================================================================

-- Her ihtiyaç için: gereken, karşılanan ve eksik miktar
CREATE OR ALTER VIEW vw_EksikKaynak AS
SELECT i.ihtiyac_id,
       b.bolge_id, b.il, b.ilce,
       k.kaynak_turu_id, k.kaynak_adi, k.birim,
       i.gereken_miktar,
       COALESCE(SUM(d.miktar), 0) AS karsilanan,
       i.gereken_miktar - COALESCE(SUM(d.miktar), 0) AS eksik,
       i.oncelik
FROM Ihtiyac i
JOIN Bolge b ON b.bolge_id = i.bolge_id
JOIN KaynakTuru k ON k.kaynak_turu_id = i.kaynak_turu_id
LEFT JOIN Dagitim d ON d.ihtiyac_id = i.ihtiyac_id
GROUP BY i.ihtiyac_id, b.bolge_id, b.il, b.ilce,
         k.kaynak_turu_id, k.kaynak_adi, k.birim, i.gereken_miktar, i.oncelik;
GO

-- Her bağış için: bağışlanan, dağıtılan ve depoda kalan miktar
CREATE OR ALTER VIEW vw_BagisKalan AS
SELECT bg.bagis_id,
       s.bagisci_id, s.ad AS bagisci_adi,
       k.kaynak_turu_id, k.kaynak_adi, k.birim,
       bg.miktar,
       COALESCE(SUM(d.miktar), 0) AS dagitilan,
       bg.miktar - COALESCE(SUM(d.miktar), 0) AS kalan,
       bg.bagis_tarihi
FROM Bagis bg
JOIN Bagisci s ON s.bagisci_id = bg.bagisci_id
JOIN KaynakTuru k ON k.kaynak_turu_id = bg.kaynak_turu_id
LEFT JOIN Dagitim d ON d.bagis_id = bg.bagis_id
GROUP BY bg.bagis_id, s.bagisci_id, s.ad, k.kaynak_turu_id, k.kaynak_adi, k.birim,
         bg.miktar, bg.bagis_tarihi;
GO

-- =====================================================================
-- 2) TRIGGER'LAR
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
               JOIN Bagis b ON b.bagis_id = x.bagis_id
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

-- BCNF notundaki kural: bir bölgeye aynı türdeki kaynak için tek depo atanabilir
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

-- =====================================================================
-- 3) STORED PROCEDURE'LAR
-- (Tablolarda IDENTITY olmadığı için yeni kimlik MAX+1 ile üretilir.)
-- =====================================================================

CREATE OR ALTER PROCEDURE sp_BagisEkle
    @bagisci_id INT, @kaynak_turu_id INT, @miktar INT
AS
BEGIN
    SET NOCOUNT ON;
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

CREATE OR ALTER PROCEDURE sp_IhtiyacEkle
    @bolge_id INT, @kaynak_turu_id INT, @gereken_miktar INT, @oncelik INT
AS
BEGIN
    SET NOCOUNT ON;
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

-- Dağıtım kaydı ekler; kural ihlallerini trigger yakalar.
CREATE OR ALTER PROCEDURE sp_DagitimEkle
    @bagis_id INT, @ihtiyac_id INT, @miktar INT
AS
BEGIN
    SET NOCOUNT ON;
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

-- =====================================================================
-- 4) HIZLI TEST (isteğe bağlı; her satırı tek tek seçip çalıştırın)
-- =====================================================================
-- SELECT * FROM vw_EksikKaynak ORDER BY oncelik DESC, eksik DESC;
-- SELECT * FROM vw_BagisKalan;
-- Aşağıdakileri sırayla, tek tek çalıştırın:
-- EXEC sp_DagitimEkle @bagis_id = 10, @ihtiyac_id = 11, @miktar = 100;   -- BAŞARILI (gıda bağışı 150, Kastamonu ihtiyacı 100)
-- EXEC sp_DagitimEkle @bagis_id = 4,  @ihtiyac_id = 2,  @miktar = 10;    -- HATA 50001: çadır bağışı su ihtiyacına gönderilemez
-- EXEC sp_DagitimEkle @bagis_id = 10, @ihtiyac_id = 4,  @miktar = 120;   -- HATA 50003: Hatay gıda ihtiyacı 600, 500 karşılanmış, 120 fazla
-- EXEC sp_DagitimEkle @bagis_id = 10, @ihtiyac_id = 4,  @miktar = 90;    -- HATA 50002: 1. satırdan sonra bağışta yalnızca 50 kalmıştır

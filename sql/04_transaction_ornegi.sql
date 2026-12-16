-- =====================================================================
-- BLM3001 Proje 7 - Afet Kaynak Yönetim Sistemi
-- 04) Final Raporu Soru 10: Transaction örneği
-- Önce 01 ve 02 numaralı dosyalar çalıştırılmış olmalıdır.
-- Bölümleri (A, B, C) sırayla, ayrı ayrı seçip çalıştırın.
--
-- Senaryo: 10 numaralı bağış (Yeşil Vadi Gıda A.Ş., 150 koli gıda) iki bölgeye
-- paylaştırılacaktır. İki dağıtım kaydı birlikte anlamlıdır; biri başarısız olursa
-- diğeri de geri alınmalıdır (atomiklik).
-- =====================================================================
USE AfetKaynakYonetimi;
GO

-- ---------------------------------------------------------------------
-- A) Başarısız transaction -> ROLLBACK
-- 1. satır geçerlidir (Kastamonu'ya 100 koli). 2. satır Hatay'a 100 koli göndermeye
-- çalışır; ancak bağışta yalnızca 50 koli kalmıştır. Trigger 50002 hatası verir ve
-- transaction geri alınır: 1. satır da kaydedilmez.
-- ---------------------------------------------------------------------
SET XACT_ABORT ON;
SELECT COUNT(*) AS islem_oncesi_dagitim FROM Dagitim;

BEGIN TRY
    BEGIN TRANSACTION;

    INSERT INTO Dagitim (dagitim_id, bagis_id, ihtiyac_id, miktar, dagitim_tarihi)
    VALUES (101, 10, 11, 100, CAST(GETDATE() AS DATE));   -- geçerli

    INSERT INTO Dagitim (dagitim_id, bagis_id, ihtiyac_id, miktar, dagitim_tarihi)
    VALUES (102, 10, 4, 100, CAST(GETDATE() AS DATE));    -- bağış miktarını aşar

    COMMIT TRANSACTION;
    PRINT N'Transaction onaylandı (COMMIT).';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT N'Transaction geri alındı (ROLLBACK): ' + ERROR_MESSAGE();
END CATCH;

SELECT COUNT(*) AS islem_sonrasi_dagitim FROM Dagitim;     -- değişmemiştir (10)
SELECT * FROM Dagitim WHERE dagitim_id IN (101, 102);      -- boş sonuç
GO

-- ---------------------------------------------------------------------
-- B) Başarılı transaction -> COMMIT
-- Miktarlar bağışın kalanına uygun seçildiğinde her iki satır birlikte kaydedilir.
-- ---------------------------------------------------------------------
SET XACT_ABORT ON;
BEGIN TRY
    BEGIN TRANSACTION;

    INSERT INTO Dagitim (dagitim_id, bagis_id, ihtiyac_id, miktar, dagitim_tarihi)
    VALUES (101, 10, 4, 100, CAST(GETDATE() AS DATE));    -- Hatay/Antakya (öncelik skoru 20)

    INSERT INTO Dagitim (dagitim_id, bagis_id, ihtiyac_id, miktar, dagitim_tarihi)
    VALUES (102, 10, 11, 50, CAST(GETDATE() AS DATE));    -- Kastamonu/Bozkurt (skor 16)

    COMMIT TRANSACTION;
    PRINT N'Transaction onaylandı (COMMIT).';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT N'Transaction geri alındı (ROLLBACK): ' + ERROR_MESSAGE();
END CATCH;

SELECT * FROM vw_BagisKalan WHERE bagis_id = 10;            -- dagitilan 150, kalan 0
SELECT * FROM vw_EksikKaynak WHERE ihtiyac_id IN (4, 11);   -- Hatay eksik 0, Kastamonu eksik 50
GO

-- ---------------------------------------------------------------------
-- C) Aynı işi saklı yordamla yapmak ve geri almak
-- usp_OtomatikDagit, fn_DagitimPlani'nın önerdiği tüm satırları tek transaction içinde ekler.
-- Örneği tekrar çalıştırabilmek için B'de eklenen satırlar önce silinir.
-- ---------------------------------------------------------------------
DELETE FROM Dagitim WHERE dagitim_id IN (101, 102);
EXEC usp_BagisEslestir @bagis_id = 10;   -- öneri: ihtiyaç 4 -> 100, ihtiyaç 11 -> 50
EXEC usp_OtomatikDagit @bagis_id = 10;   -- eklenen_dagitim = 2
SELECT * FROM vw_BagisKalan WHERE bagis_id = 10;
-- Verileri ilk hâline döndürmek için:
-- DELETE FROM Dagitim WHERE bagis_id = 10;
GO

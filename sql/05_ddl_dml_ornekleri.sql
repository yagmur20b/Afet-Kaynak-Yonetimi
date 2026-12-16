-- =====================================================================
-- BLM3001 Proje 7 - Afet Kaynak Yönetim Sistemi
-- 05) Ara Rapor 2'deki DDL (ALTER, TRUNCATE, DROP) ve DML (SELECT, UPDATE,
--     DELETE) örnekleri - Final Raporu Soru 6 ve 7 için de kullanılabilir.
-- Önce 01_tablolar_ve_veri.sql çalıştırılmış olmalıdır.
-- Dosyanın sonundaki "GERİ YÜKLEME" bölümü, UPDATE/DELETE örneklerinin
-- değiştirdiği kayıtları eski hâline getirir; böylece uygulama verisi bozulmaz.
-- =====================================================================
USE AfetKaynakYonetimi;
GO

-- ===================== DDL =====================

-- Sorgu 1.7 - ALTER TABLE ile sütun ekleme
ALTER TABLE Gonullu ADD eposta NVARCHAR(80) NULL;
GO
SELECT COLUMN_NAME AS sutun, DATA_TYPE AS veri_tipi,
       CHARACTER_MAXIMUM_LENGTH AS uzunluk, IS_NULLABLE AS bos_olabilir
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = N'Gonullu'
ORDER BY ORDINAL_POSITION;
GO

-- Sorgu 1.8 - ALTER TABLE ile kısıt ekleme
ALTER TABLE Gonullu
ADD CONSTRAINT CK_Gonullu_Eposta CHECK (eposta IS NULL OR eposta LIKE N'%_@_%._%');
SELECT name AS kisit_adi, definition AS kosul
FROM sys.check_constraints
WHERE parent_object_id = OBJECT_ID(N'Gonullu')
ORDER BY name;
GO

-- Sorgu 1.9 - ALTER TABLE ile sütun veri tipini değiştirme
ALTER TABLE Bagisci ALTER COLUMN telefon NVARCHAR(25) NULL;
SELECT COLUMN_NAME AS sutun, DATA_TYPE AS veri_tipi, CHARACTER_MAXIMUM_LENGTH AS uzunluk
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = N'Bagisci' AND COLUMN_NAME = N'telefon';
GO

-- Sorgu 1.10 - ALTER TABLE ile kısıt ve sütun silme
ALTER TABLE Gonullu DROP CONSTRAINT CK_Gonullu_Eposta;
ALTER TABLE Gonullu DROP COLUMN eposta;
SELECT COLUMN_NAME AS sutun, DATA_TYPE AS veri_tipi
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = N'Gonullu'
ORDER BY ORDINAL_POSITION;
GO

-- Sorgu 1.11 - TRUNCATE TABLE örneği
DROP TABLE IF EXISTS GeciciLog;
CREATE TABLE GeciciLog (
    log_id   INT          NOT NULL CONSTRAINT PK_GeciciLog PRIMARY KEY,
    aciklama NVARCHAR(50) NOT NULL
);
INSERT INTO GeciciLog (log_id, aciklama) VALUES (1, N'Deneme kaydı 1'), (2, N'Deneme kaydı 2');
SELECT COUNT(*) AS truncate_oncesi FROM GeciciLog;
TRUNCATE TABLE GeciciLog;
SELECT COUNT(*) AS truncate_sonrasi FROM GeciciLog;
GO

-- Sorgu 1.12 - DROP TABLE örneği
DROP TABLE GeciciLog;
SELECT OBJECT_ID(N'GeciciLog', N'U') AS nesne_kimligi;
GO

-- ===================== DML =====================

-- Sorgu 2.6 - SELECT ... WHERE: önem düzeyi en yüksek bölgeler
SELECT bolge_id, il, ilce, etkilenen_nufus
FROM Bolge
WHERE onem_duzeyi = 5;

-- Sorgu 2.7 - SELECT ... WHERE ... ORDER BY: acil ihtiyaçlar
SELECT ihtiyac_id, bolge_id, kaynak_turu_id, gereken_miktar, oncelik
FROM Ihtiyac
WHERE oncelik >= 4
ORDER BY gereken_miktar DESC;

-- Sorgu 2.8 - SELECT DISTINCT: afetten etkilenen iller
SELECT DISTINCT il
FROM Bolge
ORDER BY il;

-- Sorgu 2.9 - SELECT DISTINCT ... JOIN: büyük bağış yapan bağışçılar
SELECT DISTINCT s.ad
FROM Bagis b
JOIN Bagisci s ON s.bagisci_id = b.bagisci_id
WHERE b.miktar >= 100
ORDER BY s.ad;
GO

-- Sorgu 2.10 - UPDATE: gönüllünün müsaitlik durumu
SELECT gonullu_id, ad_soyad, musait_mi FROM Gonullu WHERE gonullu_id = 3;
UPDATE Gonullu SET musait_mi = 1 WHERE gonullu_id = 3;
SELECT gonullu_id, ad_soyad, musait_mi FROM Gonullu WHERE gonullu_id = 3;
GO

-- Sorgu 2.11 - UPDATE: ihtiyaç önceliğinin yükseltilmesi
SELECT ihtiyac_id, bolge_id, gereken_miktar, oncelik FROM Ihtiyac WHERE ihtiyac_id = 8;
UPDATE Ihtiyac SET oncelik = 5 WHERE ihtiyac_id = 8;
SELECT ihtiyac_id, bolge_id, gereken_miktar, oncelik FROM Ihtiyac WHERE ihtiyac_id = 8;
GO

-- Sorgu 2.12 - DELETE: hatalı girilen dağıtım kaydının silinmesi
SELECT COUNT(*) AS silme_oncesi FROM Dagitim;
DELETE FROM Dagitim WHERE dagitim_id = 10;
SELECT COUNT(*) AS silme_sonrasi FROM Dagitim;
GO

-- Sorgu 2.13 - DELETE: iptal edilen görevlendirmenin silinmesi
SELECT * FROM Gorevlendirme WHERE gonullu_id = 8 AND bolge_id = 7;
DELETE FROM Gorevlendirme WHERE gonullu_id = 8 AND bolge_id = 7;
SELECT * FROM Gorevlendirme WHERE gonullu_id = 8 AND bolge_id = 7;
GO

-- ===================== GERİ YÜKLEME =====================
-- Yukarıdaki UPDATE/DELETE örneklerinin etkisini geri alır (veriler ilk hâline döner).
UPDATE Gonullu SET musait_mi = 0 WHERE gonullu_id = 3;
UPDATE Ihtiyac SET oncelik = 3 WHERE ihtiyac_id = 8;
IF NOT EXISTS (SELECT 1 FROM Dagitim WHERE dagitim_id = 10)
    INSERT INTO Dagitim (dagitim_id, bagis_id, ihtiyac_id, miktar, dagitim_tarihi)
    VALUES (10, 8, 2, 5000, '2023-02-14');
IF NOT EXISTS (SELECT 1 FROM Gorevlendirme WHERE gonullu_id = 8 AND bolge_id = 7)
    INSERT INTO Gorevlendirme (gonullu_id, bolge_id, baslangic_tarihi, bitis_tarihi, gorev)
    VALUES (8, 7, '2021-08-12', '2021-08-20', N'Su baskını arama-kurtarma');
ALTER TABLE Bagisci ALTER COLUMN telefon NVARCHAR(20) NULL;
GO

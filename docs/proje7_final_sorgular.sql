-- BLM3001 Proje 7 - Final raporu sorguları (SQL Server / T-SQL)
-- Önce proje7_veritabani_mssql.sql ve sql/02_view_trigger_procedure.sql çalıştırılmış olmalıdır.
-- Her bloğu (başlıktan bir sonraki başlığa kadar) fareyle seçip F5 ile çalıştırın ve sonuç ekranının görüntüsünü alın.

USE AfetKaynak;
GO

-- ===== SORGU 8.1 - Kaynak türüne göre bağış özeti =====
SELECT k.kaynak_adi, k.birim,
       COUNT(DISTINCT s.bagisci_id) AS bagisci_sayisi,
       COUNT(*)                     AS bagis_sayisi,
       SUM(bg.miktar)               AS toplam_miktar,
       AVG(bg.miktar)               AS ortalama_miktar,
       MAX(bg.miktar)               AS en_buyuk_bagis
FROM KaynakTuru k
JOIN Bagis   bg ON bg.kaynak_turu_id = k.kaynak_turu_id
JOIN Bagisci s  ON s.bagisci_id      = bg.bagisci_id
GROUP BY k.kaynak_adi, k.birim
HAVING SUM(bg.miktar) >= 200
ORDER BY toplam_miktar DESC;

-- ===== SORGU 8.2 - Afet bazında bölge ve ihtiyaç özeti =====
SELECT a.afet_adi,
       COUNT(DISTINCT b.bolge_id) AS bolge_sayisi,
       COUNT(i.ihtiyac_id)        AS ihtiyac_sayisi,
       SUM(i.gereken_miktar)      AS toplam_gereken,
       MAX(i.oncelik)             AS en_yuksek_oncelik
FROM Afet a
JOIN Bolge   b ON b.afet_id  = a.afet_id
JOIN Ihtiyac i ON i.bolge_id = b.bolge_id
GROUP BY a.afet_adi
HAVING COUNT(i.ihtiyac_id) >= 2
ORDER BY toplam_gereken DESC;

-- ===== SORGU 8.3 - İhtiyaçların karşılanma yüzdesi =====
SELECT b.il, b.ilce, k.kaynak_adi, i.gereken_miktar,
       COUNT(d.dagitim_id) AS dagitim_sayisi,
       SUM(d.miktar)       AS dagitilan_miktar,
       CAST(SUM(d.miktar) * 100.0 / i.gereken_miktar AS DECIMAL(5,1)) AS karsilanma_yuzdesi
FROM Dagitim d
JOIN Ihtiyac    i ON i.ihtiyac_id      = d.ihtiyac_id
JOIN Bolge      b ON b.bolge_id        = i.bolge_id
JOIN KaynakTuru k ON k.kaynak_turu_id  = i.kaynak_turu_id
GROUP BY i.ihtiyac_id, b.il, b.ilce, k.kaynak_adi, i.gereken_miktar
HAVING SUM(d.miktar) >= 100
ORDER BY karsilanma_yuzdesi DESC;

-- ===== SORGU 8.4 - Uzmanlık alanına göre görevlendirme analizi =====
SELECT g.uzmanlik,
       COUNT(DISTINCT g.gonullu_id) AS gonullu_sayisi,
       COUNT(DISTINCT b.bolge_id)   AS bolge_sayisi,
       MIN(gv.baslangic_tarihi)     AS ilk_gorev_tarihi,
       MAX(gv.bitis_tarihi)         AS son_bitis_tarihi
FROM Gonullu g
JOIN Gorevlendirme gv ON gv.gonullu_id = g.gonullu_id
JOIN Bolge b          ON b.bolge_id    = gv.bolge_id
GROUP BY g.uzmanlik
HAVING COUNT(*) >= 2
ORDER BY gonullu_sayisi DESC, g.uzmanlik;

-- ===== SORGU 8.5 - Depoların hizmet verdiği bölgelerin toplam ihtiyacı =====
SELECT d.depo_adi, k.kaynak_adi,
       COUNT(DISTINCT b.bolge_id) AS bolge_sayisi,
       SUM(i.gereken_miktar)      AS toplam_gereken,
       AVG(i.oncelik * 1.0)       AS ortalama_oncelik
FROM Depo d
JOIN KaynakTuru k ON k.kaynak_turu_id = d.kaynak_turu_id
JOIN BolgeDepo bd ON bd.depo_id       = d.depo_id
JOIN Bolge b      ON b.bolge_id       = bd.bolge_id
JOIN Ihtiyac i    ON i.bolge_id       = b.bolge_id
                 AND i.kaynak_turu_id = d.kaynak_turu_id
GROUP BY d.depo_adi, k.kaynak_adi
HAVING SUM(i.gereken_miktar) > 300
ORDER BY toplam_gereken DESC;

-- ===== SORGU 9 - Transaction örneği (INSERT + UPDATE, sonra ROLLBACK) =====
SELECT COUNT(*) AS dagitim_once FROM Dagitim;

BEGIN TRANSACTION;

    INSERT INTO Dagitim (dagitim_id, bagis_id, ihtiyac_id, miktar, dagitim_tarihi)
    VALUES ((SELECT ISNULL(MAX(dagitim_id), 0) + 1 FROM Dagitim), 10, 11, 100, CAST(GETDATE() AS DATE));

    UPDATE Ihtiyac SET oncelik = 5 WHERE ihtiyac_id = 11;

    SELECT COUNT(*) AS dagitim_islem_icinde FROM Dagitim;
    SELECT ihtiyac_id, oncelik AS oncelik_islem_icinde FROM Ihtiyac WHERE ihtiyac_id = 11;

ROLLBACK TRANSACTION;   -- işlem geri alınır (onaylamak için COMMIT TRANSACTION)

SELECT COUNT(*) AS dagitim_rollback_sonrasi FROM Dagitim;
SELECT ihtiyac_id, oncelik AS oncelik_rollback_sonrasi FROM Ihtiyac WHERE ihtiyac_id = 11;

-- ===== SORGU 10.1 - View (vw_EksikKaynak) sorgusu =====
SELECT TOP 5 * FROM vw_EksikKaynak
WHERE eksik > 0
ORDER BY oncelik DESC, eksik DESC;

-- ===== SORGU 10.2 - Stored procedure (sp_DagitimEkle) çağrısı =====
BEGIN TRANSACTION;   -- demo: sonunda geri alınacak

EXEC sp_DagitimEkle @bagis_id = 10, @ihtiyac_id = 11, @miktar = 100;

SELECT * FROM Dagitim WHERE dagitim_id = (SELECT MAX(dagitim_id) FROM Dagitim);

ROLLBACK TRANSACTION;

SELECT COUNT(*) AS dagitim_rollback_sonrasi FROM Dagitim;

-- BLM3001 Proje 7 - Final raporu 10. soru gösterimleri (View ve Stored Procedure)
-- Önce sql/01 ve sql/02 dosyaları çalıştırılmış olmalıdır.
-- Her bloğu seçip F5 ile çalıştırın ve sonuç panelinin ekran görüntüsünü alın.

USE AfetKaynakYonetimi;
GO

-- ===== SORGU 10.0 - Hazırlık: 04 numaralı dosyadaki örneklerin eklediği kayıtları temizler (ekran görüntüsü gerekmez) =====
DELETE FROM Dagitim WHERE dagitim_id IN (101, 102) OR dagitim_id > 10;

-- ===== SORGU 10.1 - View (vw_EksikKaynak) =====
SELECT TOP 5 ihtiyac_id, il, ilce, kaynak_adi, gereken_miktar, karsilanan, eksik,
       oncelik, onem_duzeyi, oncelik * onem_duzeyi AS skor
FROM vw_EksikKaynak
WHERE eksik > 0
ORDER BY oncelik * onem_duzeyi DESC, eksik DESC;

-- ===== SORGU 10.2 - usp_BagisEslestir (skorlu eşleştirme önerisi) =====
EXEC usp_BagisEslestir @bagis_id = 10;   -- veriyi değiştirmez, öneri listeler

-- ===== SORGU 10.3 - usp_DagitimEkle (geri alınan gösterim) =====
BEGIN TRANSACTION;   -- gösterim: sonunda geri alınacak

EXEC usp_DagitimEkle @bagis_id = 10, @ihtiyac_id = 11, @miktar = 100;

SELECT * FROM Dagitim WHERE dagitim_id = (SELECT MAX(dagitim_id) FROM Dagitim);

ROLLBACK TRANSACTION;

SELECT COUNT(*) AS dagitim_rollback_sonrasi FROM Dagitim;

-- =====================================================================
-- BLM3001 Proje 7 - Afet Kaynak Yönetim Sistemi
-- 06) Normalizasyon öncesi (ham) örnek tablolar - Ara Rapor 1, bölüm (d)
-- Bu tablolar asıl uygulamada kullanılmaz; yalnızca normalizasyon
-- örneklerini (1NF, 2NF, 3NF, BCNF) göstermek içindir.
-- =====================================================================
USE AfetKaynakYonetimi;
GO
DROP TABLE IF EXISTS Bolge_Ihtiyac_ham, Gorevlendirme_ham, Bagis_ham, Bolge_ham, Depo_Plan_ham;
GO

CREATE TABLE Bolge_Ihtiyac_ham (
    bolge_id INT,
    il NVARCHAR(40),
    ilce NVARCHAR(40),
    ihtiyac_listesi NVARCHAR(200),
    PRIMARY KEY (bolge_id)
);
INSERT INTO Bolge_Ihtiyac_ham VALUES (1, N'Kahramanmaraş', N'Merkez', N'Çadır: 800 adet; İçme Suyu: 50000 litre');
INSERT INTO Bolge_Ihtiyac_ham VALUES (2, N'Hatay', N'Antakya', N'Çadır: 1000 adet; Gıda Kolisi: 600 koli; Tıbbi Malzeme: 400 kutu');
INSERT INTO Bolge_Ihtiyac_ham VALUES (3, N'Adıyaman', N'Merkez', N'Battaniye: 300 adet; İçme Suyu: 10000 litre');
INSERT INTO Bolge_Ihtiyac_ham VALUES (4, N'Malatya', N'Yeşilyurt', N'Jeneratör: 20 adet');
INSERT INTO Bolge_Ihtiyac_ham VALUES (5, N'Elazığ', N'Sivrice', N'Çadır: 150 adet; Battaniye: 200 adet');
INSERT INTO Bolge_Ihtiyac_ham VALUES (7, N'Kastamonu', N'Bozkurt', N'Gıda Kolisi: 100 koli');
CREATE TABLE Gorevlendirme_ham (
    gonullu_id INT,
    bolge_id INT,
    gonullu_adi NVARCHAR(60),
    uzmanlik NVARCHAR(40),
    il NVARCHAR(40),
    ilce NVARCHAR(40),
    baslangic_tarihi DATE,
    gorev NVARCHAR(80),
    PRIMARY KEY (gonullu_id, bolge_id)
);
INSERT INTO Gorevlendirme_ham VALUES (1, 1, N'Ayşe Yılmaz', N'Arama-Kurtarma', N'Kahramanmaraş', N'Merkez', N'2023-02-07', N'Enkaz arama-kurtarma');
INSERT INTO Gorevlendirme_ham VALUES (1, 2, N'Ayşe Yılmaz', N'Arama-Kurtarma', N'Hatay', N'Antakya', N'2023-02-21', N'Enkaz arama-kurtarma');
INSERT INTO Gorevlendirme_ham VALUES (2, 1, N'Mehmet Demir', N'İlk Yardım', N'Kahramanmaraş', N'Merkez', N'2023-02-07', N'Sahra revirinde ilk yardım');
INSERT INTO Gorevlendirme_ham VALUES (2, 3, N'Mehmet Demir', N'İlk Yardım', N'Adıyaman', N'Merkez', N'2023-02-16', N'İlk yardım noktası');
INSERT INTO Gorevlendirme_ham VALUES (3, 5, N'Zeynep Kaya', N'Psikososyal Destek', N'Elazığ', N'Sivrice', N'2020-01-27', N'Psikososyal destek');
INSERT INTO Gorevlendirme_ham VALUES (4, 2, N'Ali Çelik', N'Lojistik', N'Hatay', N'Antakya', N'2023-02-08', N'Depo ve dağıtım koordinasyonu');
INSERT INTO Gorevlendirme_ham VALUES (4, 4, N'Ali Çelik', N'Lojistik', N'Malatya', N'Yeşilyurt', N'2023-03-11', N'Depo ve dağıtım koordinasyonu');
INSERT INTO Gorevlendirme_ham VALUES (5, 3, N'Elif Şahin', N'Hemşirelik', N'Adıyaman', N'Merkez', N'2023-02-09', N'Tıbbi destek');
INSERT INTO Gorevlendirme_ham VALUES (6, 5, N'Mustafa Arslan', N'Lojistik', N'Elazığ', N'Sivrice', N'2020-01-25', N'Çadır kurulumu');
INSERT INTO Gorevlendirme_ham VALUES (7, 6, N'Fatma Öztürk', N'İlk Yardım', N'Elazığ', N'Merkez', N'2020-01-26', N'İlk yardım noktası');
INSERT INTO Gorevlendirme_ham VALUES (8, 7, N'Emre Koç', N'Arama-Kurtarma', N'Kastamonu', N'Bozkurt', N'2021-08-12', N'Su baskını arama-kurtarma');
CREATE TABLE Bagis_ham (
    bagis_id INT,
    bagisci_id INT,
    bagisci_adi NVARCHAR(80),
    bagisci_telefon NVARCHAR(20),
    kaynak_turu_id INT,
    kaynak_adi NVARCHAR(50),
    birim NVARCHAR(20),
    miktar INT,
    bagis_tarihi DATE,
    PRIMARY KEY (bagis_id)
);
INSERT INTO Bagis_ham VALUES (1, 1, N'Yeşil Vadi Gıda A.Ş.', N'0212 000 10 01', 4, N'Gıda Kolisi', N'koli', 500, N'2023-02-08');
INSERT INTO Bagis_ham VALUES (2, 1, N'Yeşil Vadi Gıda A.Ş.', N'0212 000 10 01', 2, N'İçme Suyu', N'litre', 20000, N'2023-02-09');
INSERT INTO Bagis_ham VALUES (3, 2, N'Ahmet Kara', N'0555 200 00 02', 3, N'Battaniye', N'adet', 100, N'2023-02-08');
INSERT INTO Bagis_ham VALUES (4, 3, N'Umut Lojistik Ltd.', N'0312 000 10 03', 1, N'Çadır', N'adet', 200, N'2023-02-10');
INSERT INTO Bagis_ham VALUES (5, 3, N'Umut Lojistik Ltd.', N'0312 000 10 03', 6, N'Jeneratör', N'adet', 15, N'2023-02-12');
INSERT INTO Bagis_ham VALUES (6, 4, N'Selin Aydın', N'0555 200 00 04', 3, N'Battaniye', N'adet', 50, N'2023-02-11');
INSERT INTO Bagis_ham VALUES (7, 5, N'Anadolu Tıp Vakfı', N'0232 000 10 05', 5, N'Tıbbi Malzeme', N'kutu', 300, N'2023-02-09');
INSERT INTO Bagis_ham VALUES (8, 6, N'Burak Yıldız', N'0555 200 00 06', 2, N'İçme Suyu', N'litre', 5000, N'2023-02-13');
INSERT INTO Bagis_ham VALUES (9, 3, N'Umut Lojistik Ltd.', N'0312 000 10 03', 1, N'Çadır', N'adet', 80, N'2020-01-27');
INSERT INTO Bagis_ham VALUES (10, 1, N'Yeşil Vadi Gıda A.Ş.', N'0212 000 10 01', 4, N'Gıda Kolisi', N'koli', 150, N'2020-01-28');
CREATE TABLE Bolge_ham (
    bolge_id INT,
    il NVARCHAR(40),
    ilce NVARCHAR(40),
    etkilenen_nufus INT,
    onem_duzeyi INT,
    afet_id INT,
    afet_adi NVARCHAR(80),
    afet_turu NVARCHAR(30),
    afet_tarihi DATE,
    PRIMARY KEY (bolge_id)
);
INSERT INTO Bolge_ham VALUES (1, N'Kahramanmaraş', N'Merkez', 150000, 5, 1, N'Kahramanmaraş Depremi', N'Deprem', N'2023-02-06');
INSERT INTO Bolge_ham VALUES (2, N'Hatay', N'Antakya', 180000, 5, 1, N'Kahramanmaraş Depremi', N'Deprem', N'2023-02-06');
INSERT INTO Bolge_ham VALUES (3, N'Adıyaman', N'Merkez', 90000, 4, 1, N'Kahramanmaraş Depremi', N'Deprem', N'2023-02-06');
INSERT INTO Bolge_ham VALUES (4, N'Malatya', N'Yeşilyurt', 70000, 4, 1, N'Kahramanmaraş Depremi', N'Deprem', N'2023-02-06');
INSERT INTO Bolge_ham VALUES (5, N'Elazığ', N'Sivrice', 12000, 5, 2, N'Elazığ Depremi', N'Deprem', N'2020-01-24');
INSERT INTO Bolge_ham VALUES (6, N'Elazığ', N'Merkez', 60000, 3, 2, N'Elazığ Depremi', N'Deprem', N'2020-01-24');
INSERT INTO Bolge_ham VALUES (7, N'Kastamonu', N'Bozkurt', 8000, 4, 3, N'Karadeniz Sel Felaketi', N'Sel', N'2021-08-11');
INSERT INTO Bolge_ham VALUES (8, N'Sinop', N'Ayancık', 6000, 3, 3, N'Karadeniz Sel Felaketi', N'Sel', N'2021-08-11');
CREATE TABLE Depo_Plan_ham (
    bolge_id INT,
    kaynak_turu_id INT,
    depo_id INT,
    PRIMARY KEY (bolge_id, kaynak_turu_id)
);
INSERT INTO Depo_Plan_ham VALUES (1, 1, 1);
INSERT INTO Depo_Plan_ham VALUES (1, 2, 2);
INSERT INTO Depo_Plan_ham VALUES (1, 4, 4);
INSERT INTO Depo_Plan_ham VALUES (2, 1, 1);
INSERT INTO Depo_Plan_ham VALUES (2, 2, 2);
INSERT INTO Depo_Plan_ham VALUES (2, 3, 3);
INSERT INTO Depo_Plan_ham VALUES (2, 4, 4);
INSERT INTO Depo_Plan_ham VALUES (3, 2, 2);
INSERT INTO Depo_Plan_ham VALUES (3, 3, 3);
INSERT INTO Depo_Plan_ham VALUES (5, 1, 1);
GO

-- Kayıpsız birleşim kontrolü (Ara Rapor 1 - Örnek 5): BolgeDepo JOIN Depo sonucu ham tabloyla
-- birebir aynı olduğu için bu EXCEPT sorgusu boş sonuç döndürmelidir.
SELECT bd.bolge_id, d.kaynak_turu_id, bd.depo_id FROM BolgeDepo bd JOIN Depo d ON d.depo_id = bd.depo_id
EXCEPT
SELECT bolge_id, kaynak_turu_id, depo_id FROM Depo_Plan_ham;

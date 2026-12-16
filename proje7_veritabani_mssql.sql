-- BLM3001 Veritabanı Yönetim Sistemleri - Ara Rapor 1
-- Proje 7: Deprem/Afet Sonrası Kaynak Yönetim Sistemi
-- SQL Server (T-SQL) sürümü: Türkçe karakterler için NVARCHAR ve N'...' kullanılmıştır.

CREATE DATABASE AfetKaynak;
GO
USE AfetKaynak;
GO

-- ===== 1) NİHAİ (NORMALLEŞTİRİLMİŞ) TABLOLAR =====
CREATE TABLE Afet (
    afet_id INT,
    afet_adi NVARCHAR(80) NOT NULL,
    afet_turu NVARCHAR(30) NOT NULL,
    afet_tarihi DATE NOT NULL,
    buyukluk NVARCHAR(30),
    PRIMARY KEY (afet_id)
);
CREATE TABLE Bolge (
    bolge_id INT,
    afet_id INT NOT NULL,
    il NVARCHAR(40) NOT NULL,
    ilce NVARCHAR(40) NOT NULL,
    etkilenen_nufus INT NOT NULL,
    onem_duzeyi INT NOT NULL,
    PRIMARY KEY (bolge_id),
    FOREIGN KEY (afet_id) REFERENCES Afet (afet_id),
    CHECK (etkilenen_nufus >= 0),
    CHECK (onem_duzeyi BETWEEN 1 AND 5)
);
CREATE TABLE Gonullu (
    gonullu_id INT,
    ad_soyad NVARCHAR(60) NOT NULL,
    telefon NVARCHAR(20) NOT NULL UNIQUE,
    uzmanlik NVARCHAR(40) NOT NULL,
    musait_mi SMALLINT NOT NULL,
    PRIMARY KEY (gonullu_id),
    CHECK (musait_mi IN (0, 1))
);
CREATE TABLE Gorevlendirme (
    gonullu_id INT,
    bolge_id INT,
    baslangic_tarihi DATE NOT NULL,
    bitis_tarihi DATE,
    gorev NVARCHAR(80) NOT NULL,
    PRIMARY KEY (gonullu_id, bolge_id),
    FOREIGN KEY (gonullu_id) REFERENCES Gonullu (gonullu_id),
    FOREIGN KEY (bolge_id) REFERENCES Bolge (bolge_id),
    CHECK (bitis_tarihi IS NULL OR bitis_tarihi >= baslangic_tarihi)
);
CREATE TABLE Bagisci (
    bagisci_id INT,
    ad NVARCHAR(80) NOT NULL,
    bagisci_turu NVARCHAR(10) NOT NULL,
    telefon NVARCHAR(20),
    eposta NVARCHAR(80),
    PRIMARY KEY (bagisci_id),
    CHECK (bagisci_turu IN ('Bireysel', 'Kurumsal'))
);
CREATE TABLE KaynakTuru (
    kaynak_turu_id INT,
    kaynak_adi NVARCHAR(50) NOT NULL UNIQUE,
    birim NVARCHAR(20) NOT NULL,
    PRIMARY KEY (kaynak_turu_id)
);
CREATE TABLE Bagis (
    bagis_id INT,
    bagisci_id INT NOT NULL,
    kaynak_turu_id INT NOT NULL,
    miktar INT NOT NULL,
    bagis_tarihi DATE NOT NULL,
    PRIMARY KEY (bagis_id),
    FOREIGN KEY (bagisci_id) REFERENCES Bagisci (bagisci_id),
    FOREIGN KEY (kaynak_turu_id) REFERENCES KaynakTuru (kaynak_turu_id),
    CHECK (miktar > 0)
);
CREATE TABLE Ihtiyac (
    ihtiyac_id INT,
    bolge_id INT NOT NULL,
    kaynak_turu_id INT NOT NULL,
    gereken_miktar INT NOT NULL,
    oncelik INT NOT NULL,
    talep_tarihi DATE NOT NULL,
    PRIMARY KEY (ihtiyac_id),
    FOREIGN KEY (bolge_id) REFERENCES Bolge (bolge_id),
    FOREIGN KEY (kaynak_turu_id) REFERENCES KaynakTuru (kaynak_turu_id),
    CHECK (gereken_miktar > 0),
    CHECK (oncelik BETWEEN 1 AND 5)
);
CREATE TABLE Dagitim (
    dagitim_id INT,
    bagis_id INT NOT NULL,
    ihtiyac_id INT NOT NULL,
    miktar INT NOT NULL,
    dagitim_tarihi DATE NOT NULL,
    PRIMARY KEY (dagitim_id),
    FOREIGN KEY (bagis_id) REFERENCES Bagis (bagis_id),
    FOREIGN KEY (ihtiyac_id) REFERENCES Ihtiyac (ihtiyac_id),
    CHECK (miktar > 0)
);
CREATE TABLE Depo (
    depo_id INT,
    depo_adi NVARCHAR(60) NOT NULL,
    kaynak_turu_id INT NOT NULL,
    PRIMARY KEY (depo_id),
    FOREIGN KEY (kaynak_turu_id) REFERENCES KaynakTuru (kaynak_turu_id)
);
CREATE TABLE BolgeDepo (
    bolge_id INT,
    depo_id INT,
    PRIMARY KEY (bolge_id, depo_id),
    FOREIGN KEY (bolge_id) REFERENCES Bolge (bolge_id),
    FOREIGN KEY (depo_id) REFERENCES Depo (depo_id)
);

-- ===== 2) ÖRNEK VERİ GİRİŞİ =====
-- Afet
INSERT INTO Afet VALUES (1, N'Kahramanmaraş Depremi', N'Deprem', N'2023-02-06', N'7.7 Mw');
INSERT INTO Afet VALUES (2, N'Elazığ Depremi', N'Deprem', N'2020-01-24', N'6.8 Mw');
INSERT INTO Afet VALUES (3, N'Karadeniz Sel Felaketi', N'Sel', N'2021-08-11', N'Orta şiddetli');
-- Bolge
INSERT INTO Bolge VALUES (1, 1, N'Kahramanmaraş', N'Merkez', 150000, 5);
INSERT INTO Bolge VALUES (2, 1, N'Hatay', N'Antakya', 180000, 5);
INSERT INTO Bolge VALUES (3, 1, N'Adıyaman', N'Merkez', 90000, 4);
INSERT INTO Bolge VALUES (4, 1, N'Malatya', N'Yeşilyurt', 70000, 4);
INSERT INTO Bolge VALUES (5, 2, N'Elazığ', N'Sivrice', 12000, 5);
INSERT INTO Bolge VALUES (6, 2, N'Elazığ', N'Merkez', 60000, 3);
INSERT INTO Bolge VALUES (7, 3, N'Kastamonu', N'Bozkurt', 8000, 4);
INSERT INTO Bolge VALUES (8, 3, N'Sinop', N'Ayancık', 6000, 3);
-- Gonullu
INSERT INTO Gonullu VALUES (1, N'Ayşe Yılmaz', N'0555 100 00 01', N'Arama-Kurtarma', 1);
INSERT INTO Gonullu VALUES (2, N'Mehmet Demir', N'0555 100 00 02', N'İlk Yardım', 1);
INSERT INTO Gonullu VALUES (3, N'Zeynep Kaya', N'0555 100 00 03', N'Psikososyal Destek', 0);
INSERT INTO Gonullu VALUES (4, N'Ali Çelik', N'0555 100 00 04', N'Lojistik', 1);
INSERT INTO Gonullu VALUES (5, N'Elif Şahin', N'0555 100 00 05', N'Hemşirelik', 1);
INSERT INTO Gonullu VALUES (6, N'Mustafa Arslan', N'0555 100 00 06', N'Lojistik', 1);
INSERT INTO Gonullu VALUES (7, N'Fatma Öztürk', N'0555 100 00 07', N'İlk Yardım', 1);
INSERT INTO Gonullu VALUES (8, N'Emre Koç', N'0555 100 00 08', N'Arama-Kurtarma', 0);
-- Gorevlendirme
INSERT INTO Gorevlendirme VALUES (1, 1, N'2023-02-07', N'2023-02-20', N'Enkaz arama-kurtarma');
INSERT INTO Gorevlendirme VALUES (1, 2, N'2023-02-21', N'2023-03-05', N'Enkaz arama-kurtarma');
INSERT INTO Gorevlendirme VALUES (2, 1, N'2023-02-07', N'2023-02-15', N'Sahra revirinde ilk yardım');
INSERT INTO Gorevlendirme VALUES (2, 3, N'2023-02-16', N'2023-02-28', N'İlk yardım noktası');
INSERT INTO Gorevlendirme VALUES (4, 2, N'2023-02-08', N'2023-03-10', N'Depo ve dağıtım koordinasyonu');
INSERT INTO Gorevlendirme VALUES (4, 4, N'2023-03-11', N'2023-03-25', N'Depo ve dağıtım koordinasyonu');
INSERT INTO Gorevlendirme VALUES (5, 3, N'2023-02-09', N'2023-02-25', N'Tıbbi destek');
INSERT INTO Gorevlendirme VALUES (6, 5, N'2020-01-25', N'2020-02-05', N'Çadır kurulumu');
INSERT INTO Gorevlendirme VALUES (7, 6, N'2020-01-26', N'2020-02-02', N'İlk yardım noktası');
INSERT INTO Gorevlendirme VALUES (3, 5, N'2020-01-27', N'2020-02-10', N'Psikososyal destek');
INSERT INTO Gorevlendirme VALUES (8, 7, N'2021-08-12', N'2021-08-20', N'Su baskını arama-kurtarma');
-- Bagisci
INSERT INTO Bagisci VALUES (1, N'Yeşil Vadi Gıda A.Ş.', N'Kurumsal', N'0212 000 10 01', N'iletisim@yesilvadi.example');
INSERT INTO Bagisci VALUES (2, N'Ahmet Kara', N'Bireysel', N'0555 200 00 02', N'ahmet.kara@example.com');
INSERT INTO Bagisci VALUES (3, N'Umut Lojistik Ltd.', N'Kurumsal', N'0312 000 10 03', N'bagis@umutlojistik.example');
INSERT INTO Bagisci VALUES (4, N'Selin Aydın', N'Bireysel', N'0555 200 00 04', N'selin.aydin@example.com');
INSERT INTO Bagisci VALUES (5, N'Anadolu Tıp Vakfı', N'Kurumsal', N'0232 000 10 05', N'vakif@anadolutip.example');
INSERT INTO Bagisci VALUES (6, N'Burak Yıldız', N'Bireysel', N'0555 200 00 06', N'burak.yildiz@example.com');
-- KaynakTuru
INSERT INTO KaynakTuru VALUES (1, N'Çadır', N'adet');
INSERT INTO KaynakTuru VALUES (2, N'İçme Suyu', N'litre');
INSERT INTO KaynakTuru VALUES (3, N'Battaniye', N'adet');
INSERT INTO KaynakTuru VALUES (4, N'Gıda Kolisi', N'koli');
INSERT INTO KaynakTuru VALUES (5, N'Tıbbi Malzeme', N'kutu');
INSERT INTO KaynakTuru VALUES (6, N'Jeneratör', N'adet');
-- Bagis
INSERT INTO Bagis VALUES (1, 1, 4, 500, N'2023-02-08');
INSERT INTO Bagis VALUES (2, 1, 2, 20000, N'2023-02-09');
INSERT INTO Bagis VALUES (3, 2, 3, 100, N'2023-02-08');
INSERT INTO Bagis VALUES (4, 3, 1, 200, N'2023-02-10');
INSERT INTO Bagis VALUES (5, 3, 6, 15, N'2023-02-12');
INSERT INTO Bagis VALUES (6, 4, 3, 50, N'2023-02-11');
INSERT INTO Bagis VALUES (7, 5, 5, 300, N'2023-02-09');
INSERT INTO Bagis VALUES (8, 6, 2, 5000, N'2023-02-13');
INSERT INTO Bagis VALUES (9, 3, 1, 80, N'2020-01-27');
INSERT INTO Bagis VALUES (10, 1, 4, 150, N'2020-01-28');
-- Ihtiyac
INSERT INTO Ihtiyac VALUES (1, 1, 1, 800, 5, N'2023-02-07');
INSERT INTO Ihtiyac VALUES (2, 1, 2, 50000, 5, N'2023-02-07');
INSERT INTO Ihtiyac VALUES (3, 2, 1, 1000, 5, N'2023-02-08');
INSERT INTO Ihtiyac VALUES (4, 2, 4, 600, 4, N'2023-02-08');
INSERT INTO Ihtiyac VALUES (5, 2, 5, 400, 5, N'2023-02-09');
INSERT INTO Ihtiyac VALUES (6, 3, 3, 300, 4, N'2023-02-10');
INSERT INTO Ihtiyac VALUES (7, 3, 2, 10000, 3, N'2023-02-10');
INSERT INTO Ihtiyac VALUES (8, 4, 6, 20, 3, N'2023-02-12');
INSERT INTO Ihtiyac VALUES (9, 5, 1, 150, 5, N'2020-01-25');
INSERT INTO Ihtiyac VALUES (10, 5, 3, 200, 4, N'2020-01-25');
INSERT INTO Ihtiyac VALUES (11, 7, 4, 100, 4, N'2021-08-12');
-- Dagitim
INSERT INTO Dagitim VALUES (1, 4, 1, 200, N'2023-02-11');
INSERT INTO Dagitim VALUES (2, 2, 2, 20000, N'2023-02-10');
INSERT INTO Dagitim VALUES (3, 1, 4, 300, N'2023-02-12');
INSERT INTO Dagitim VALUES (4, 1, 4, 200, N'2023-02-14');
INSERT INTO Dagitim VALUES (5, 3, 6, 100, N'2023-02-12');
INSERT INTO Dagitim VALUES (6, 6, 6, 50, N'2023-02-13');
INSERT INTO Dagitim VALUES (7, 7, 5, 300, N'2023-02-11');
INSERT INTO Dagitim VALUES (8, 5, 8, 15, N'2023-02-15');
INSERT INTO Dagitim VALUES (9, 9, 9, 80, N'2020-01-28');
INSERT INTO Dagitim VALUES (10, 8, 2, 5000, N'2023-02-14');
-- Depo
INSERT INTO Depo VALUES (1, N'Merkez Çadır Deposu', 1);
INSERT INTO Depo VALUES (2, N'Merkez Su Deposu', 2);
INSERT INTO Depo VALUES (3, N'Merkez Battaniye Deposu', 3);
INSERT INTO Depo VALUES (4, N'Merkez Gıda Deposu', 4);
INSERT INTO Depo VALUES (5, N'Merkez Tıbbi Malzeme Deposu', 5);
-- BolgeDepo
INSERT INTO BolgeDepo VALUES (1, 1);
INSERT INTO BolgeDepo VALUES (1, 2);
INSERT INTO BolgeDepo VALUES (1, 4);
INSERT INTO BolgeDepo VALUES (2, 1);
INSERT INTO BolgeDepo VALUES (2, 2);
INSERT INTO BolgeDepo VALUES (2, 3);
INSERT INTO BolgeDepo VALUES (2, 4);
INSERT INTO BolgeDepo VALUES (3, 2);
INSERT INTO BolgeDepo VALUES (3, 3);
INSERT INTO BolgeDepo VALUES (5, 1);

-- ===== 3) NORMALLEŞTİRME ÖNCESİ ÖRNEK (HAM) TABLOLAR - Rapor bölüm (d) =====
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

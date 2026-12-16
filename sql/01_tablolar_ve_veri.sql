-- =====================================================================
-- BLM3001 Veritabanı Yönetim Sistemleri - Proje 7
-- Deprem / Afet Sonrası Kaynak Yönetim Sistemi
-- 01) Veri tabanı, tablolar (DDL), indeksler ve örnek veriler (DML)
-- SQL Server (T-SQL). SSMS'te açıp tamamını F5 ile çalıştırın.
-- Tablo ve kısıt adları Ara Rapor 2 (Soru 1 ve Soru 2) ile birebir aynıdır.
-- Dosya tekrar çalıştırılabilir: tablolar varsa silinip yeniden oluşturulur.
-- =====================================================================

IF DB_ID(N'AfetKaynakYonetimi') IS NULL
    CREATE DATABASE AfetKaynakYonetimi COLLATE Turkish_CI_AS;
GO
USE AfetKaynakYonetimi;
GO

-- Yeniden kurulum için: önce bağımlı (alt) tablolar, sonra üst tablolar silinir.
DROP TABLE IF EXISTS BolgeDepo, Depo, Dagitim, Ihtiyac, Bagis, KaynakTuru, Bagisci,
                     Gorevlendirme, Gonullu, Bolge, Afet;
GO

-- ===== 1) TABLOLAR (Ara Rapor 2 - Sorgu 1.2 ... 1.6) =====
CREATE TABLE Afet (
    afet_id     INT          NOT NULL,
    afet_adi    NVARCHAR(80) NOT NULL,
    afet_turu   NVARCHAR(30) NOT NULL CONSTRAINT DF_Afet_Tur DEFAULT N'Deprem',
    afet_tarihi DATE         NOT NULL,
    buyukluk    NVARCHAR(30) NULL,
    CONSTRAINT PK_Afet PRIMARY KEY (afet_id),
    CONSTRAINT CK_Afet_Tur CHECK (afet_turu IN (N'Deprem', N'Sel', N'Yangın', N'Heyelan', N'Fırtına'))
);

CREATE TABLE Bolge (
    bolge_id        INT          NOT NULL,
    afet_id         INT          NOT NULL,
    il              NVARCHAR(40) NOT NULL,
    ilce            NVARCHAR(40) NOT NULL,
    etkilenen_nufus INT          NOT NULL CONSTRAINT DF_Bolge_Nufus DEFAULT 0,
    onem_duzeyi     INT          NOT NULL CONSTRAINT DF_Bolge_Onem DEFAULT 3,
    CONSTRAINT PK_Bolge PRIMARY KEY (bolge_id),
    CONSTRAINT FK_Bolge_Afet FOREIGN KEY (afet_id) REFERENCES Afet (afet_id),
    CONSTRAINT CK_Bolge_Nufus CHECK (etkilenen_nufus >= 0),
    CONSTRAINT CK_Bolge_Onem CHECK (onem_duzeyi BETWEEN 1 AND 5)
);

CREATE TABLE Gonullu (
    gonullu_id INT          NOT NULL,
    ad_soyad   NVARCHAR(60) NOT NULL,
    telefon    NVARCHAR(20) NOT NULL,
    uzmanlik   NVARCHAR(40) NOT NULL,
    musait_mi  SMALLINT     NOT NULL CONSTRAINT DF_Gonullu_Musait DEFAULT 1,
    CONSTRAINT PK_Gonullu PRIMARY KEY (gonullu_id),
    CONSTRAINT UQ_Gonullu_Telefon UNIQUE (telefon),
    CONSTRAINT CK_Gonullu_Musait CHECK (musait_mi IN (0, 1))
);

CREATE TABLE Gorevlendirme (
    gonullu_id       INT          NOT NULL,
    bolge_id         INT          NOT NULL,
    baslangic_tarihi DATE         NOT NULL,
    bitis_tarihi     DATE         NULL,
    gorev            NVARCHAR(80) NOT NULL,
    CONSTRAINT PK_Gorevlendirme PRIMARY KEY (gonullu_id, bolge_id),
    CONSTRAINT FK_Gorevlendirme_Gonullu FOREIGN KEY (gonullu_id) REFERENCES Gonullu (gonullu_id),
    CONSTRAINT FK_Gorevlendirme_Bolge FOREIGN KEY (bolge_id) REFERENCES Bolge (bolge_id),
    CONSTRAINT CK_Gorevlendirme_Tarih CHECK (bitis_tarihi IS NULL OR bitis_tarihi >= baslangic_tarihi)
);

CREATE TABLE Bagisci (
    bagisci_id   INT          NOT NULL,
    ad           NVARCHAR(80) NOT NULL,
    bagisci_turu NVARCHAR(10) NOT NULL CONSTRAINT DF_Bagisci_Tur DEFAULT N'Bireysel',
    telefon      NVARCHAR(20) NULL,
    eposta       NVARCHAR(80) NULL,
    CONSTRAINT PK_Bagisci PRIMARY KEY (bagisci_id),
    CONSTRAINT CK_Bagisci_Tur CHECK (bagisci_turu IN (N'Bireysel', N'Kurumsal'))
);

CREATE TABLE KaynakTuru (
    kaynak_turu_id INT          NOT NULL,
    kaynak_adi     NVARCHAR(50) NOT NULL,
    birim          NVARCHAR(20) NOT NULL,
    CONSTRAINT PK_KaynakTuru PRIMARY KEY (kaynak_turu_id),
    CONSTRAINT UQ_KaynakTuru_Adi UNIQUE (kaynak_adi)
);

CREATE TABLE Bagis (
    bagis_id       INT  NOT NULL,
    bagisci_id     INT  NOT NULL,
    kaynak_turu_id INT  NOT NULL,
    miktar         INT  NOT NULL,
    bagis_tarihi   DATE NOT NULL CONSTRAINT DF_Bagis_Tarih DEFAULT (CAST(GETDATE() AS DATE)),
    CONSTRAINT PK_Bagis PRIMARY KEY (bagis_id),
    CONSTRAINT FK_Bagis_Bagisci FOREIGN KEY (bagisci_id) REFERENCES Bagisci (bagisci_id),
    CONSTRAINT FK_Bagis_KaynakTuru FOREIGN KEY (kaynak_turu_id) REFERENCES KaynakTuru (kaynak_turu_id),
    CONSTRAINT CK_Bagis_Miktar CHECK (miktar > 0)
);

CREATE TABLE Ihtiyac (
    ihtiyac_id     INT  NOT NULL,
    bolge_id       INT  NOT NULL,
    kaynak_turu_id INT  NOT NULL,
    gereken_miktar INT  NOT NULL,
    oncelik        INT  NOT NULL CONSTRAINT DF_Ihtiyac_Oncelik DEFAULT 3,
    talep_tarihi   DATE NOT NULL CONSTRAINT DF_Ihtiyac_Tarih DEFAULT (CAST(GETDATE() AS DATE)),
    CONSTRAINT PK_Ihtiyac PRIMARY KEY (ihtiyac_id),
    CONSTRAINT FK_Ihtiyac_Bolge FOREIGN KEY (bolge_id) REFERENCES Bolge (bolge_id),
    CONSTRAINT FK_Ihtiyac_KaynakTuru FOREIGN KEY (kaynak_turu_id) REFERENCES KaynakTuru (kaynak_turu_id),
    CONSTRAINT CK_Ihtiyac_Miktar CHECK (gereken_miktar > 0),
    CONSTRAINT CK_Ihtiyac_Oncelik CHECK (oncelik BETWEEN 1 AND 5)
);

CREATE TABLE Dagitim (
    dagitim_id     INT  NOT NULL,
    bagis_id       INT  NOT NULL,
    ihtiyac_id     INT  NOT NULL,
    miktar         INT  NOT NULL,
    dagitim_tarihi DATE NOT NULL CONSTRAINT DF_Dagitim_Tarih DEFAULT (CAST(GETDATE() AS DATE)),
    CONSTRAINT PK_Dagitim PRIMARY KEY (dagitim_id),
    CONSTRAINT FK_Dagitim_Bagis FOREIGN KEY (bagis_id) REFERENCES Bagis (bagis_id),
    CONSTRAINT FK_Dagitim_Ihtiyac FOREIGN KEY (ihtiyac_id) REFERENCES Ihtiyac (ihtiyac_id),
    CONSTRAINT CK_Dagitim_Miktar CHECK (miktar > 0)
);

CREATE TABLE Depo (
    depo_id        INT          NOT NULL,
    depo_adi       NVARCHAR(60) NOT NULL,
    kaynak_turu_id INT          NOT NULL,
    CONSTRAINT PK_Depo PRIMARY KEY (depo_id),
    CONSTRAINT FK_Depo_KaynakTuru FOREIGN KEY (kaynak_turu_id) REFERENCES KaynakTuru (kaynak_turu_id)
);

CREATE TABLE BolgeDepo (
    bolge_id INT NOT NULL,
    depo_id  INT NOT NULL,
    CONSTRAINT PK_BolgeDepo PRIMARY KEY (bolge_id, depo_id),
    CONSTRAINT FK_BolgeDepo_Bolge FOREIGN KEY (bolge_id) REFERENCES Bolge (bolge_id),
    CONSTRAINT FK_BolgeDepo_Depo FOREIGN KEY (depo_id) REFERENCES Depo (depo_id)
);
GO

-- ===== 2) YABANCI ANAHTAR İNDEKSLERİ (optimizasyon) =====
-- SQL Server yabancı anahtar sütunlarına otomatik indeks açmaz. Ara Rapor 1 (e) bölümünde
-- belirtildiği gibi JOIN maliyetini düşürmek için FK sütunlarına indeks eklenmiştir.
-- INCLUDE (miktar): view'lardaki SUM(miktar) toplamları tabloya inmeden indeksten okunur.
CREATE INDEX IX_Bolge_Afet            ON Bolge (afet_id);
CREATE INDEX IX_Gorevlendirme_Bolge   ON Gorevlendirme (bolge_id);
CREATE INDEX IX_Bagis_Bagisci         ON Bagis (bagisci_id);
CREATE INDEX IX_Bagis_KaynakTuru      ON Bagis (kaynak_turu_id);
CREATE INDEX IX_Ihtiyac_Bolge         ON Ihtiyac (bolge_id);
CREATE INDEX IX_Ihtiyac_KaynakTuru    ON Ihtiyac (kaynak_turu_id);
CREATE INDEX IX_Dagitim_Bagis         ON Dagitim (bagis_id)   INCLUDE (miktar);
CREATE INDEX IX_Dagitim_Ihtiyac       ON Dagitim (ihtiyac_id) INCLUDE (miktar);
CREATE INDEX IX_Depo_KaynakTuru       ON Depo (kaynak_turu_id);
CREATE INDEX IX_BolgeDepo_Depo        ON BolgeDepo (depo_id);
GO

-- ===== 3) ÖRNEK VERİLER (Ara Rapor 2 - Sorgu 2.1 ... 2.5) =====
INSERT INTO Afet (afet_id, afet_adi, afet_turu, afet_tarihi, buyukluk) VALUES
 (1, N'Kahramanmaraş Depremi', N'Deprem', '2023-02-06', N'7.7 Mw'),
 (2, N'Elazığ Depremi', N'Deprem', '2020-01-24', N'6.8 Mw'),
 (3, N'Karadeniz Sel Felaketi', N'Sel', '2021-08-11', N'Orta şiddetli');

INSERT INTO Bolge (bolge_id, afet_id, il, ilce, etkilenen_nufus, onem_duzeyi) VALUES
 (1, 1, N'Kahramanmaraş', N'Merkez', 150000, 5),
 (2, 1, N'Hatay', N'Antakya', 180000, 5),
 (3, 1, N'Adıyaman', N'Merkez', 90000, 4),
 (4, 1, N'Malatya', N'Yeşilyurt', 70000, 4),
 (5, 2, N'Elazığ', N'Sivrice', 12000, 5),
 (6, 2, N'Elazığ', N'Merkez', 60000, 3),
 (7, 3, N'Kastamonu', N'Bozkurt', 8000, 4),
 (8, 3, N'Sinop', N'Ayancık', 6000, 3);

INSERT INTO Gonullu (gonullu_id, ad_soyad, telefon, uzmanlik, musait_mi) VALUES
 (1, N'Ayşe Yılmaz', N'0555 100 00 01', N'Arama-Kurtarma', 1),
 (2, N'Mehmet Demir', N'0555 100 00 02', N'İlk Yardım', 1),
 (3, N'Zeynep Kaya', N'0555 100 00 03', N'Psikososyal Destek', 0),
 (4, N'Ali Çelik', N'0555 100 00 04', N'Lojistik', 1),
 (5, N'Elif Şahin', N'0555 100 00 05', N'Hemşirelik', 1),
 (6, N'Mustafa Arslan', N'0555 100 00 06', N'Lojistik', 1),
 (7, N'Fatma Öztürk', N'0555 100 00 07', N'İlk Yardım', 1),
 (8, N'Emre Koç', N'0555 100 00 08', N'Arama-Kurtarma', 0);

INSERT INTO Gorevlendirme (gonullu_id, bolge_id, baslangic_tarihi, bitis_tarihi, gorev) VALUES
 (1, 1, '2023-02-07', '2023-02-20', N'Enkaz arama-kurtarma'),
 (1, 2, '2023-02-21', '2023-03-05', N'Enkaz arama-kurtarma'),
 (2, 1, '2023-02-07', '2023-02-15', N'Sahra revirinde ilk yardım'),
 (2, 3, '2023-02-16', '2023-02-28', N'İlk yardım noktası'),
 (4, 2, '2023-02-08', '2023-03-10', N'Depo ve dağıtım koordinasyonu'),
 (4, 4, '2023-03-11', '2023-03-25', N'Depo ve dağıtım koordinasyonu'),
 (5, 3, '2023-02-09', '2023-02-25', N'Tıbbi destek'),
 (6, 5, '2020-01-25', '2020-02-05', N'Çadır kurulumu'),
 (7, 6, '2020-01-26', '2020-02-02', N'İlk yardım noktası'),
 (3, 5, '2020-01-27', '2020-02-10', N'Psikososyal destek'),
 (8, 7, '2021-08-12', '2021-08-20', N'Su baskını arama-kurtarma');

INSERT INTO Bagisci (bagisci_id, ad, bagisci_turu, telefon, eposta) VALUES
 (1, N'Yeşil Vadi Gıda A.Ş.', N'Kurumsal', N'0212 000 10 01', N'iletisim@yesilvadi.example'),
 (2, N'Ahmet Kara', N'Bireysel', N'0555 200 00 02', N'ahmet.kara@example.com'),
 (3, N'Umut Lojistik Ltd.', N'Kurumsal', N'0312 000 10 03', N'bagis@umutlojistik.example'),
 (4, N'Selin Aydın', N'Bireysel', N'0555 200 00 04', N'selin.aydin@example.com'),
 (5, N'Anadolu Tıp Vakfı', N'Kurumsal', N'0232 000 10 05', N'vakif@anadolutip.example'),
 (6, N'Burak Yıldız', N'Bireysel', N'0555 200 00 06', N'burak.yildiz@example.com');

INSERT INTO KaynakTuru (kaynak_turu_id, kaynak_adi, birim) VALUES
 (1, N'Çadır', N'adet'),
 (2, N'İçme Suyu', N'litre'),
 (3, N'Battaniye', N'adet'),
 (4, N'Gıda Kolisi', N'koli'),
 (5, N'Tıbbi Malzeme', N'kutu'),
 (6, N'Jeneratör', N'adet');

INSERT INTO Bagis (bagis_id, bagisci_id, kaynak_turu_id, miktar, bagis_tarihi) VALUES
 (1, 1, 4, 500, '2023-02-08'),
 (2, 1, 2, 20000, '2023-02-09'),
 (3, 2, 3, 100, '2023-02-08'),
 (4, 3, 1, 200, '2023-02-10'),
 (5, 3, 6, 15, '2023-02-12'),
 (6, 4, 3, 50, '2023-02-11'),
 (7, 5, 5, 300, '2023-02-09'),
 (8, 6, 2, 5000, '2023-02-13'),
 (9, 3, 1, 80, '2020-01-27'),
 (10, 1, 4, 150, '2020-01-28');

INSERT INTO Ihtiyac (ihtiyac_id, bolge_id, kaynak_turu_id, gereken_miktar, oncelik, talep_tarihi) VALUES
 (1, 1, 1, 800, 5, '2023-02-07'),
 (2, 1, 2, 50000, 5, '2023-02-07'),
 (3, 2, 1, 1000, 5, '2023-02-08'),
 (4, 2, 4, 600, 4, '2023-02-08'),
 (5, 2, 5, 400, 5, '2023-02-09'),
 (6, 3, 3, 300, 4, '2023-02-10'),
 (7, 3, 2, 10000, 3, '2023-02-10'),
 (8, 4, 6, 20, 3, '2023-02-12'),
 (9, 5, 1, 150, 5, '2020-01-25'),
 (10, 5, 3, 200, 4, '2020-01-25'),
 (11, 7, 4, 100, 4, '2021-08-12');

INSERT INTO Dagitim (dagitim_id, bagis_id, ihtiyac_id, miktar, dagitim_tarihi) VALUES
 (1, 4, 1, 200, '2023-02-11'),
 (2, 2, 2, 20000, '2023-02-10'),
 (3, 1, 4, 300, '2023-02-12'),
 (4, 1, 4, 200, '2023-02-14'),
 (5, 3, 6, 100, '2023-02-12'),
 (6, 6, 6, 50, '2023-02-13'),
 (7, 7, 5, 300, '2023-02-11'),
 (8, 5, 8, 15, '2023-02-15'),
 (9, 9, 9, 80, '2020-01-28'),
 (10, 8, 2, 5000, '2023-02-14');

INSERT INTO Depo (depo_id, depo_adi, kaynak_turu_id) VALUES
 (1, N'Merkez Çadır Deposu', 1),
 (2, N'Merkez Su Deposu', 2),
 (3, N'Merkez Battaniye Deposu', 3),
 (4, N'Merkez Gıda Deposu', 4),
 (5, N'Merkez Tıbbi Malzeme Deposu', 5);

INSERT INTO BolgeDepo (bolge_id, depo_id) VALUES
 (1, 1), (1, 2), (1, 4),
 (2, 1), (2, 2), (2, 3), (2, 4),
 (3, 2), (3, 3),
 (5, 1);
GO

-- Kontrol: her tablonun satır sayısı
SELECT 'Afet' AS tablo, COUNT(*) AS satir_sayisi FROM Afet
UNION ALL SELECT 'Bolge', COUNT(*) FROM Bolge
UNION ALL SELECT 'Gonullu', COUNT(*) FROM Gonullu
UNION ALL SELECT 'Gorevlendirme', COUNT(*) FROM Gorevlendirme
UNION ALL SELECT 'Bagisci', COUNT(*) FROM Bagisci
UNION ALL SELECT 'KaynakTuru', COUNT(*) FROM KaynakTuru
UNION ALL SELECT 'Bagis', COUNT(*) FROM Bagis
UNION ALL SELECT 'Ihtiyac', COUNT(*) FROM Ihtiyac
UNION ALL SELECT 'Dagitim', COUNT(*) FROM Dagitim
UNION ALL SELECT 'Depo', COUNT(*) FROM Depo
UNION ALL SELECT 'BolgeDepo', COUNT(*) FROM BolgeDepo;
-- Beklenen: 3, 8, 8, 11, 6, 6, 10, 11, 10, 5, 10

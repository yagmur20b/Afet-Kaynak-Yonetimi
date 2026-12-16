# Afet Kaynak Yönetim Sistemi – React + Flask + SQL Server

BLM3001 Veritabanı Yönetim Sistemleri dersi, Proje 7: Deprem / Afet Sonrası Kaynak Yönetim Sistemi.
Bölgelerin kaynak ihtiyaçlarını, bağışları, dağıtımları, gönüllü görevlendirmelerini ve depo–bölge
ilişkilerini tek veri tabanında toplar; bağışları ihtiyaçlarla skorlu olarak eşleştirir.

- **Veri tabanı:** Microsoft SQL Server (T-SQL), veri tabanı adı `AfetKaynakYonetimi` (Turkish_CI_AS)
- **Arka uç:** Python Flask, SQL Server'a `pyodbc` ile bağlanır; tüm veri erişimi SQL sorguları,
  view'lar ve saklı yordamlar üzerinden yapılır (ORM kullanılmaz)
- **Arayüz:** React (Vite). Derlenmiş hâli `frontend/dist` içinde hazırdır; çalıştırmak için Node gerekmez.

## Klasör yapısı

| Dosya | İçerik | Rapor karşılığı |
|---|---|---|
| `sql/01_tablolar_ve_veri.sql` | Veri tabanı, 11 tablo (adlandırılmış PK/FK/UNIQUE/CHECK/DEFAULT kısıtları), FK indeksleri, örnek veriler | Ara Rapor 2 Soru 1–2; Final: DDL ve DML soruları |
| `sql/02_view_trigger_procedure.sql` | 3 view, eşleştirme fonksiyonu, 5 trigger, 5 saklı yordam | Final: View ve Stored Procedure sorusu |
| `sql/03_ileri_sorgular.sql` | JOIN + aggregate + GROUP BY + HAVING içeren 5 ileri sorgu (beklenen sonuçlarıyla) | Final: 5 ileri SQL sorgusu |
| `sql/04_transaction_ornegi.sql` | COMMIT ve ROLLBACK ile sonuçlanan transaction örnekleri | Final: Transaction sorusu |
| `sql/05_ddl_dml_ornekleri.sql` | ALTER, TRUNCATE, DROP, SELECT, UPDATE, DELETE örnekleri (+ geri yükleme) | Ara Rapor 2; Final: DDL ve DML soruları |
| `sql/06_normalizasyon_ham_tablolar.sql` | Normalizasyon öncesi `_ham` tablolar (1NF, 2NF, 3NF, BCNF) | Ara Rapor 1 (d) |
| `app.py` | Flask JSON API | Final: arayüz sorusu |
| `frontend/src/` | React ekranları (`App.jsx`), API çağrıları (`api.js`), stil | Final: arayüz sorusu |

## Kurulum ve çalıştırma

1. SSMS'te dosyaları sırayla açıp F5 ile çalıştırın: `sql/01_...`, `sql/02_...`
   (03–06 isteğe bağlıdır; 03 ve 04 sunumda gösterilecek sorgulardır).
   SQL Server 2016 SP1 veya üzeri gerekir (`CREATE OR ALTER`, `DROP ... IF EXISTS`).
2. Bu klasörde terminal açın:
   ```
   python -m venv venv
   venv\Scripts\activate
   pip install -r requirements.txt
   python app.py
   ```
3. Tarayıcıda http://127.0.0.1:5000 adresini açın.

## Bağlantı ayarı

Varsayılan: sunucu `localhost`, veri tabanı `AfetKaynakYonetimi`, Windows kimlik doğrulaması.
Farklı ayar gerekiyorsa `python app.py` öncesinde ortam değişkeni verin (şifre koda yazılmaz):

```
set VTYS_SERVER=localhost\SQLEXPRESS
set VTYS_USER=sa
set VTYS_PASSWORD=sifreniz
```

`VTYS_USER` boşsa Windows kimlik doğrulaması kullanılır. "ODBC Driver 17 veya 18 for SQL Server" kurulu olmalıdır.
Hata ayıklama modu için `set VTYS_DEBUG=1`.

## Arayüz ekranları

| Ekran | Kullandığı veri tabanı nesnesi |
|---|---|
| Genel durum | `vw_EksikKaynak`, `vw_BagisKalan` (skora göre en acil 5 eksik) |
| Bölgeler | `vw_BolgeOzet` (ihtiyaç, ortalama karşılanma, gönüllü ve depo sayısı) |
| Gönüllüler | `Gonullu`, `Gorevlendirme`, `Bolge` |
| Eksik kaynak raporu | `vw_EksikKaynak` (ile göre filtre) |
| İhtiyaç / Bağış ekle | `usp_IhtiyacEkle`, `usp_BagisEkle` |
| Dağıtım ekle | `usp_DagitimEkle`, `usp_BagisEslestir` (skorlu öneri), `usp_OtomatikDagit` (tek transaction) |
| Rapor sorguları | `sql/03_ileri_sorgular.sql` dosyasındaki 5 sorguyu çalıştırıp sonuçlarını gösterir |

Kural ihlalleri (tür uyuşmazlığı, bağışın/ihtiyacın aşılması, bir bölgeye aynı türden iki depo)
trigger'lar tarafından engellenir ve SQL Server'ın hata mesajı arayüzde gösterilir.

## API uçları (`app.py`)

GET: `/api/ozet`, `/api/bolgeler`, `/api/gonulluler`, `/api/rapor?il=`, `/api/listeler`, `/api/bagislar`,
`/api/dagitim/secenekler`, `/api/eslestir/<bagis_id>`, `/api/sorgular`
POST: `/api/ihtiyac`, `/api/bagis`, `/api/dagitim`, `/api/otomatik-dagitim`

## React kodunu değiştirmek isterseniz (Node.js gerekir)

```
cd frontend
npm install
npm run dev      # geliştirme: http://localhost:5173 (Flask de aynı anda çalışmalı)
npm run build    # değişiklikleri frontend/dist içine derler; Flask bunu sunar
```

## Hata alırsanız

- Sayfa "derlenmemiş" diyorsa: `frontend/dist` klasörü eksik; `npm run build` çalıştırın.
- `Invalid object name 'vw_EksikKaynak'` veya `usp_...` bulunamadı: `sql/02_view_trigger_procedure.sql` çalıştırılmamış.
- `Cannot open database "AfetKaynakYonetimi"`: `sql/01_tablolar_ve_veri.sql` çalıştırılmamış.
- Sürücü/bağlantı hatası: ODBC sürücüsünü ve bağlantı ayarlarını kontrol edin.

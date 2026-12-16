# Afet Kaynak Yönetim Sistemi – React + Flask

Arayüz React ile yazıldı ve **derlenmiş hâli hazır** (`frontend/dist`). Çalıştırmak için sadece Python yeterli.
Arka uçta Flask, SQL Server'a `pyodbc` ile bağlanıp React'e JSON verir.

## Çalıştırma (Python yeterli)
1. SSMS'te sırayla çalıştırın (F5): `proje7_veritabani_mssql.sql`, sonra `sql/02_view_trigger_procedure.sql`
2. Bu klasörde terminal açın:
   ```
   python -m venv venv
   venv\Scripts\activate
   pip install -r requirements.txt
   python app.py
   ```
3. Tarayıcıda http://127.0.0.1:5000 adresini açın.

## Bağlantı ayarı
`app.py` başındaki `SERVER`, `DATABASE`, `USE_WINDOWS_AUTH` değerleri. Varsayılan: `localhost`, `AfetKaynak`, Windows kimlik doğrulaması.
Kullanıcı adı/şifre için `USE_WINDOWS_AUTH = False` yapıp `SQL_USER` ve `SQL_PASSWORD` yazın.
"ODBC Driver 17 veya 18 for SQL Server" kurulu olmalı.

## React kodunu değiştirmek isterseniz (Node.js gerekir)
```
cd frontend
npm install
npm run dev      # geliştirme: http://localhost:5173 (Flask de aynı anda çalışmalı)
npm run build    # değişiklikleri frontend/dist içine derler; Flask bunu sunar
```
Kod: `frontend/src/App.jsx` (ekranlar), `frontend/src/api.js` (API çağrıları), `frontend/src/styles.css`.

## API uçları (app.py)
GET: /api/ozet, /api/bolgeler, /api/rapor?il=, /api/listeler, /api/bagislar, /api/dagitim/secenekler
POST: /api/ihtiyac, /api/bagis, /api/dagitim

## Hata alırsanız
- Sayfa "derlenmemiş" diyorsa: `frontend/dist` klasörü eksik; `npm run build` çalıştırın.
- `Invalid object name 'vw_EksikKaynak'`: `sql/02_view_trigger_procedure.sql` çalıştırılmamış.
- Sürücü/bağlantı hatası: ODBC sürücüsünü ve `app.py` ayarlarını kontrol edin.

# -*- coding: utf-8 -*-
"""Afet Kaynak Yönetim Sistemi - Flask JSON API (SQL Server / pyodbc) + React arayüzü.

React arayüzü derlenmiş hâliyle (frontend/dist) bu uygulama tarafından sunulur;
yani çalıştırmak için yalnızca Python gerekir.
"""
import os
import re
import datetime
import decimal
import pyodbc
from flask import Flask, jsonify, request, send_from_directory

# ---------------------------------------------------------------
# BAĞLANTI AYARLARI
# Ortam değişkeniyle (ör. set VTYS_SERVER=.\SQLEXPRESS) ya da doğrudan
# buradaki varsayılan değerler değiştirilerek ayarlanır. Şifreyi koda yazıp
# GitHub'a göndermemek için ortam değişkeni kullanılması önerilir.
# ---------------------------------------------------------------
SERVER = os.getenv("VTYS_SERVER", "localhost")
DATABASE = os.getenv("VTYS_DATABASE", "AfetKaynakYonetimi")
SQL_USER = os.getenv("VTYS_USER", "")          # boşsa Windows kimlik doğrulaması kullanılır
SQL_PASSWORD = os.getenv("VTYS_PASSWORD", "")
USE_WINDOWS_AUTH = not SQL_USER

BASE = os.path.dirname(os.path.abspath(__file__))
DIST = os.path.join(BASE, "frontend", "dist")
SORGU_DOSYASI = os.path.join(BASE, "sql", "03_ileri_sorgular.sql")


def _driver():
    """Bilgisayarda kurulu en yeni SQL Server ODBC sürücüsünü seçer."""
    adaylar = [d for d in pyodbc.drivers() if "SQL Server" in d]
    for tercih in ("ODBC Driver 18 for SQL Server", "ODBC Driver 17 for SQL Server"):
        if tercih in adaylar:
            return tercih
    return adaylar[-1] if adaylar else "SQL Server"


def conn_str():
    s = f"DRIVER={{{_driver()}}};SERVER={SERVER};DATABASE={DATABASE};TrustServerCertificate=yes;Encrypt=no;"
    if USE_WINDOWS_AUTH:
        s += "Trusted_Connection=yes;"
    else:
        s += f"UID={SQL_USER};PWD={SQL_PASSWORD};"
    return s


def get_conn():
    return pyodbc.connect(conn_str())


def _duz(v):
    """JSON'a çevrilemeyen tipleri (tarih, decimal) düz değere çevirir."""
    if isinstance(v, (datetime.date, datetime.datetime)):
        return v.isoformat()
    if isinstance(v, decimal.Decimal):
        return int(v) if v == v.to_integral_value() else float(v)
    return v


def query(sql, params=()):
    """SELECT çalıştırır, satırları sözlük listesi olarak döndürür."""
    with get_conn() as c:
        cur = c.cursor()
        cur.execute(sql, params)
        cols = [d[0] for d in cur.description]
        return [{k: _duz(v) for k, v in zip(cols, r)} for r in cur.fetchall()]


def execute(sql, params=()):
    """EXEC usp_... çalıştırır, işlemi onaylar ve yordamın döndürdüğü ilk satırı verir."""
    with get_conn() as c:
        cur = c.cursor()
        cur.execute(sql, params)
        sonuc = None
        # usp_* sonuç satırı (yeni_id vb.) döndürür; tüm sonuçlar okunmadan commit edilirse
        # yordam tamamlanmaz. Okuma sırasında gelen SQL hataları yutulmaz, çağırana iletilir.
        if cur.description:
            cols = [d[0] for d in cur.description]
            satir = cur.fetchone()
            sonuc = {k: _duz(v) for k, v in zip(cols, satir)} if satir else None
        while cur.nextset():
            pass
        c.commit()
        return sonuc


def hata_metni(e):
    """pyodbc hatasından kullanıcıya gösterilecek SQL Server mesajını ayıklar."""
    m = re.search(r"\[SQL Server\](.*?)(?: \(\d+\)| \[SQL Server\]|$)", str(e))
    return m.group(1).strip() if m else str(e)


app = Flask(__name__, static_folder=None)
app.json.sort_keys = False      # sütunlar SQL'deki sırayla gönderilsin (rapor sorguları tablosu için)


def islem(fonksiyon, mesaj):
    """POST işlemlerini sarar: başarıda {ok}, hatada 400 + {hata} döndürür."""
    try:
        sonuc = fonksiyon()
        return jsonify(ok=True, mesaj=mesaj(sonuc) if callable(mesaj) else mesaj, sonuc=sonuc)
    except pyodbc.Error as e:
        return jsonify(hata=hata_metni(e)), 400
    except (ValueError, KeyError, TypeError):
        return jsonify(hata="Eksik veya hatalı alan."), 400


# ---------------------------- API ----------------------------
@app.get("/api/ozet")
def api_ozet():
    # Dört sayım tek sorguda (tek bağlantı, tek gidiş-dönüş) alınır.
    ozet = query("""SELECT (SELECT COUNT(*) FROM Bolge)                      AS bolge,
                           (SELECT COUNT(*) FROM vw_EksikKaynak WHERE eksik > 0) AS ihtiyac,
                           (SELECT COUNT(*) FROM vw_BagisKalan WHERE kalan > 0)  AS bagis,
                           (SELECT COUNT(*) FROM Gonullu WHERE musait_mi = 1)  AS gonullu""")[0]
    return jsonify(
        ozet=ozet,
        acil=query("""SELECT TOP 5 * FROM vw_EksikKaynak WHERE eksik > 0
                       ORDER BY oncelik * onem_duzeyi DESC, eksik DESC"""),
    )


@app.get("/api/bolgeler")
def api_bolgeler():
    return jsonify(query("SELECT * FROM vw_BolgeOzet ORDER BY onem_duzeyi DESC, bolge_id"))


@app.get("/api/gonulluler")
def api_gonulluler():
    gonulluler = query("""SELECT gonullu_id, ad_soyad, telefon, uzmanlik, musait_mi
                            FROM Gonullu ORDER BY musait_mi DESC, ad_soyad""")
    gorevler = query("""SELECT g.gonullu_id, b.il, b.ilce, g.gorev, g.baslangic_tarihi, g.bitis_tarihi
                          FROM Gorevlendirme g JOIN Bolge b ON b.bolge_id = g.bolge_id
                         ORDER BY g.baslangic_tarihi""")
    for k in gonulluler:
        k["gorevler"] = [g for g in gorevler if g["gonullu_id"] == k["gonullu_id"]]
    return jsonify(gonulluler)


@app.get("/api/rapor")
def api_rapor():
    il = request.args.get("il", "").strip()
    sql, params = "SELECT * FROM vw_EksikKaynak", ()
    if il:
        sql, params = sql + " WHERE il = ?", (il,)
    return jsonify(query(sql + " ORDER BY oncelik DESC, eksik DESC", params))


@app.get("/api/listeler")
def api_listeler():
    """Formlardaki açılır listeler için ortak veriler."""
    return jsonify(
        iller=[r["il"] for r in query("SELECT DISTINCT il FROM Bolge ORDER BY il")],
        bolgeler=query("SELECT bolge_id, il, ilce FROM Bolge ORDER BY il, ilce"),
        kaynaklar=query("SELECT kaynak_turu_id, kaynak_adi, birim FROM KaynakTuru ORDER BY kaynak_adi"),
        bagiscilar=query("SELECT bagisci_id, ad FROM Bagisci ORDER BY ad"),
    )


@app.get("/api/bagislar")
def api_bagislar():
    return jsonify(query("SELECT TOP 10 * FROM vw_BagisKalan ORDER BY bagis_id DESC"))


@app.get("/api/dagitim/secenekler")
def api_dagitim_secenekler():
    return jsonify(
        bagislar=query("SELECT * FROM vw_BagisKalan WHERE kalan > 0 ORDER BY kaynak_adi, bagis_id"),
        ihtiyaclar=query("SELECT * FROM vw_EksikKaynak WHERE eksik > 0 ORDER BY oncelik DESC, kaynak_adi"),
    )


@app.get("/api/eslestir/<int:bagis_id>")
def api_eslestir(bagis_id):
    """usp_BagisEslestir: seçilen bağış için skorlu dağıtım önerisi (veriyi değiştirmez)."""
    try:
        return jsonify(query("EXEC usp_BagisEslestir ?", (bagis_id,)))
    except pyodbc.Error as e:
        return jsonify(hata=hata_metni(e)), 400


def _sorgulari_oku():
    """sql/03_ileri_sorgular.sql dosyasındaki '-- #SORGU n | başlık' bloklarını ayırır."""
    with open(SORGU_DOSYASI, encoding="utf-8-sig") as f:
        metin = f.read()
    sorgular = []
    for m in re.finditer(r"^-- #SORGU (\d+) \| ([^\n]+)\n(.*?)^GO\s*$", metin, re.M | re.S):
        satirlar = m.group(3).splitlines()
        amac = " ".join(l.split(":", 1)[1].strip() for l in satirlar if l.startswith("-- Amaç:"))
        sql = "\n".join(l for l in satirlar if not l.startswith("--")).strip()
        sorgular.append({"no": int(m.group(1)), "baslik": m.group(2).strip(), "amac": amac, "sql": sql})
    return sorgular


@app.get("/api/sorgular")
def api_sorgular():
    """Final raporundaki 5 ileri sorguyu dosyadan okur, çalıştırır ve sonuçlarıyla döndürür."""
    sonuc = []
    for s in _sorgulari_oku():
        try:
            s["satirlar"] = query(s["sql"])
        except pyodbc.Error as e:
            s["satirlar"], s["hata"] = [], hata_metni(e)
        sonuc.append(s)
    return jsonify(sonuc)


@app.post("/api/ihtiyac")
def api_ihtiyac():
    d = request.get_json(force=True, silent=True) or {}
    return islem(lambda: execute("EXEC usp_IhtiyacEkle ?, ?, ?, ?",
                                 (int(d["bolge_id"]), int(d["kaynak_turu_id"]),
                                  int(d["gereken_miktar"]), int(d["oncelik"]))),
                 lambda r: f"İhtiyaç kaydedildi (no: {r['yeni_id']})." if r else "İhtiyaç kaydedildi.")


@app.post("/api/bagis")
def api_bagis():
    d = request.get_json(force=True, silent=True) or {}
    return islem(lambda: execute("EXEC usp_BagisEkle ?, ?, ?",
                                 (int(d["bagisci_id"]), int(d["kaynak_turu_id"]), int(d["miktar"]))),
                 lambda r: f"Bağış kaydedildi (no: {r['yeni_id']})." if r else "Bağış kaydedildi.")


@app.post("/api/dagitim")
def api_dagitim():
    d = request.get_json(force=True, silent=True) or {}
    # Kural ihlalleri (tür uyuşmazlığı, fazla miktar) veri tabanındaki trigger'dan gelir.
    return islem(lambda: execute("EXEC usp_DagitimEkle ?, ?, ?",
                                 (int(d["bagis_id"]), int(d["ihtiyac_id"]), int(d["miktar"]))),
                 "Dağıtım kaydedildi.")


@app.post("/api/otomatik-dagitim")
def api_otomatik_dagitim():
    """usp_OtomatikDagit: önerilen planın tamamını tek transaction içinde uygular."""
    d = request.get_json(force=True, silent=True) or {}
    return islem(lambda: execute("EXEC usp_OtomatikDagit ?", (int(d["bagis_id"]),)),
                 lambda r: f"{r['eklenen_dagitim']} dağıtım kaydı tek transaction ile eklendi."
                 if r else "Otomatik dağıtım tamamlandı.")


# ------------------------ React arayüzü ------------------------
@app.get("/")
def anasayfa():
    if not os.path.exists(os.path.join(DIST, "index.html")):
        return ("React arayüzü derlenmemiş. frontend klasöründe 'npm install' ve 'npm run build' çalıştırın.", 404)
    return send_from_directory(DIST, "index.html")


@app.get("/<path:dosya>")
def statik(dosya):
    return send_from_directory(DIST, dosya)


if __name__ == "__main__":
    # Hata ayıklama modu yalnızca VTYS_DEBUG=1 verildiğinde açılır (güvenlik).
    app.run(debug=os.getenv("VTYS_DEBUG") == "1")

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
# BAĞLANTI AYARLARI - gerekirse burayı değiştirin
# ---------------------------------------------------------------
SERVER = "localhost"
DATABASE = "AfetKaynak"
USE_WINDOWS_AUTH = True          # False ise aşağıdaki kullanıcı adı/şifre kullanılır
SQL_USER = "sa"
SQL_PASSWORD = "sifreniz"

BASE = os.path.dirname(os.path.abspath(__file__))
DIST = os.path.join(BASE, "frontend", "dist")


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
    """EXEC sp_... çalıştırır ve işlemi onaylar."""
    with get_conn() as c:
        cur = c.cursor()
        cur.execute(sql, params)
        try:
            cur.fetchall()           # sp_* yeni_id döndürür; okunmazsa işlem tamamlanmaz
        except pyodbc.Error:
            pass
        c.commit()


def hata_metni(e):
    """pyodbc hatasından kullanıcıya gösterilecek SQL Server mesajını ayıklar."""
    m = re.search(r"\[SQL Server\](.*?)(?: \(\d+\)| \[SQL Server\]|$)", str(e))
    return m.group(1).strip() if m else str(e)


app = Flask(__name__, static_folder=None)


def islem(fonksiyon, mesaj):
    """POST işlemlerini sarar: başarıda {ok}, hatada 400 + {hata} döndürür."""
    try:
        fonksiyon()
        return jsonify(ok=True, mesaj=mesaj)
    except pyodbc.Error as e:
        return jsonify(hata=hata_metni(e)), 400
    except (ValueError, KeyError, TypeError):
        return jsonify(hata="Eksik veya hatalı alan."), 400


# ---------------------------- API ----------------------------
@app.get("/api/ozet")
def api_ozet():
    sayim = lambda sql: query(sql)[0]["n"]
    return jsonify(
        ozet={
            "bolge": sayim("SELECT COUNT(*) AS n FROM Bolge"),
            "ihtiyac": sayim("SELECT COUNT(*) AS n FROM Ihtiyac"),
            "bagis": sayim("SELECT COUNT(*) AS n FROM Bagis"),
            "gonullu": sayim("SELECT COUNT(*) AS n FROM Gonullu WHERE musait_mi = 1"),
        },
        acil=query("SELECT TOP 5 * FROM vw_EksikKaynak WHERE eksik > 0 ORDER BY oncelik DESC, eksik DESC"),
    )


@app.get("/api/bolgeler")
def api_bolgeler():
    return jsonify(query("""SELECT b.bolge_id, a.afet_adi, b.il, b.ilce, b.etkilenen_nufus, b.onem_duzeyi
                              FROM Bolge b JOIN Afet a ON a.afet_id = b.afet_id
                             ORDER BY b.onem_duzeyi DESC, b.bolge_id"""))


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


@app.post("/api/ihtiyac")
def api_ihtiyac():
    d = request.get_json(force=True, silent=True) or {}
    return islem(lambda: execute("EXEC sp_IhtiyacEkle ?, ?, ?, ?",
                                 (int(d["bolge_id"]), int(d["kaynak_turu_id"]),
                                  int(d["gereken_miktar"]), int(d["oncelik"]))),
                 "İhtiyaç kaydedildi.")


@app.post("/api/bagis")
def api_bagis():
    d = request.get_json(force=True, silent=True) or {}
    return islem(lambda: execute("EXEC sp_BagisEkle ?, ?, ?",
                                 (int(d["bagisci_id"]), int(d["kaynak_turu_id"]), int(d["miktar"]))),
                 "Bağış kaydedildi.")


@app.post("/api/dagitim")
def api_dagitim():
    d = request.get_json(force=True, silent=True) or {}
    # Kural ihlalleri (tür uyuşmazlığı, fazla miktar) veri tabanındaki trigger'dan gelir.
    return islem(lambda: execute("EXEC sp_DagitimEkle ?, ?, ?",
                                 (int(d["bagis_id"]), int(d["ihtiyac_id"]), int(d["miktar"]))),
                 "Dağıtım kaydedildi.")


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
    app.run(debug=True)

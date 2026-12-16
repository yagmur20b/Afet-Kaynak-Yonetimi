import { useEffect, useState, useCallback } from "react";
import { get, post } from "./api.js";

const SAYFALAR = [
  ["ozet", "Genel durum"],
  ["bolgeler", "Bölgeler"],
  ["gonulluler", "Gönüllüler"],
  ["rapor", "Eksik kaynak raporu"],
  ["ihtiyac", "İhtiyaç ekle"],
  ["bagis", "Bağış ekle"],
  ["dagitim", "Dağıtım ekle"],
  ["sorgular", "Rapor sorguları"],
];

// ---------- küçük yardımcı bileşenler ----------
function Yukleniyor({ hata }) {
  return <p className={hata ? "mesaj hata" : "not"}>{hata || "Yükleniyor…"}</p>;
}

function Ilerleme({ karsilanan, gereken }) {
  const yuzde = Math.min(100, Math.round((karsilanan / gereken) * 100));
  const renk = yuzde >= 100 ? "yesil" : yuzde >= 50 ? "sari" : "kirmizi";
  return (
    <div className="ilerleme" title={`%${yuzde} karşılandı`}>
      <div className={`dolgu ${renk}`} style={{ width: `${yuzde}%` }} />
      <span>%{yuzde}</span>
    </div>
  );
}

function Mesaj({ m }) {
  if (!m) return null;
  return <div className={`mesaj ${m.tur}`}>{m.metin}</div>;
}

// Veriyi yükleyen küçük kanca (hook)
function useVeri(url) {
  const [veri, setVeri] = useState(null);
  const [hata, setHata] = useState("");
  const yukle = useCallback(() => {
    setHata("");
    get(url).then(setVeri).catch((e) => setHata(e.message));
  }, [url]);
  useEffect(yukle, [yukle]);
  return [veri, hata, yukle];
}

// ---------- sayfalar ----------
function Ozet() {
  const [d, hata] = useVeri("/api/ozet");
  if (!d) return <Yukleniyor hata={hata} />;
  const kartlar = [
    ["bolge", "Etkilenen bölge"],
    ["ihtiyac", "Eksiği olan ihtiyaç"],
    ["bagis", "Dağıtılmayı bekleyen bağış"],
    ["gonullu", "Müsait gönüllü"],
  ];
  return (
    <>
      <h2>Genel durum</h2>
      <div className="kartlar">
        {kartlar.map(([k, ad]) => (
          <div className="kart" key={k}>
            <b>{d.ozet[k]}</b>
            {ad}
          </div>
        ))}
      </div>
      <h2>En acil 5 eksik kaynak</h2>
      <RaporTablosu satirlar={d.acil} />
      <p className="not">Sıralama: ihtiyaç önceliği × bölge önem düzeyi (skor), sonra eksik miktar.</p>
    </>
  );
}

function RaporTablosu({ satirlar }) {
  return (
    <table>
      <thead>
        <tr>
          <th>Bölge</th><th>Kaynak</th><th>Gereken</th><th>Karşılanan</th><th>Eksik</th><th>Karşılanma</th><th>Öncelik</th>
        </tr>
      </thead>
      <tbody>
        {satirlar.map((r) => (
          <tr key={r.ihtiyac_id}>
            <td>{r.il} / {r.ilce}</td>
            <td>{r.kaynak_adi}</td>
            <td>{r.gereken_miktar} {r.birim}</td>
            <td>{r.karsilanan}</td>
            <td className={r.eksik > 0 ? "eksik" : ""}>{r.eksik}</td>
            <td style={{ minWidth: 120 }}><Ilerleme karsilanan={r.karsilanan} gereken={r.gereken_miktar} /></td>
            <td><span className={`rozet o${r.oncelik}`}>{r.oncelik}</span></td>
          </tr>
        ))}
        {satirlar.length === 0 && (
          <tr><td colSpan="7">Kayıt bulunamadı.</td></tr>
        )}
      </tbody>
    </table>
  );
}

function Bolgeler() {
  const [rows, hata] = useVeri("/api/bolgeler");
  if (!rows) return <Yukleniyor hata={hata} />;
  return (
    <>
      <h2>Etkilenen bölgeler</h2>
      <table>
        <thead>
          <tr>
            <th>No</th><th>Afet</th><th>İl / İlçe</th><th>Etkilenen nüfus</th><th>Önem</th>
            <th>İhtiyaç (eksik)</th><th>Ort. karşılanma</th><th>Gönüllü</th><th>Depo</th>
          </tr>
        </thead>
        <tbody>
          {rows.map((r) => (
            <tr key={r.bolge_id}>
              <td>{r.bolge_id}</td><td>{r.afet_adi}</td><td>{r.il} / {r.ilce}</td>
              <td>{r.etkilenen_nufus.toLocaleString("tr-TR")}</td>
              <td><span className={`rozet o${r.onem_duzeyi}`}>{r.onem_duzeyi}</span></td>
              <td>{r.ihtiyac_sayisi} ({r.eksik_kalem})</td>
              <td style={{ minWidth: 120 }}>
                {r.karsilanma_yuzdesi == null ? "—" : <Ilerleme karsilanan={r.karsilanma_yuzdesi} gereken={100} />}
              </td>
              <td>{r.gonullu_sayisi}</td><td>{r.depo_sayisi}</td>
            </tr>
          ))}
        </tbody>
      </table>
      <p className="not">Kaynak: vw_BolgeOzet görünümü. Karşılanma yüzdesi her ihtiyaç kalemi için ayrı hesaplanıp ortalanır.</p>
    </>
  );
}

function Gonulluler() {
  const [rows, hata] = useVeri("/api/gonulluler");
  if (!rows) return <Yukleniyor hata={hata} />;
  return (
    <>
      <h2>Gönüllüler ve görevlendirmeleri</h2>
      <table>
        <thead>
          <tr><th>Ad soyad</th><th>Uzmanlık</th><th>Telefon</th><th>Durum</th><th>Görevlendirmeler</th></tr>
        </thead>
        <tbody>
          {rows.map((g) => (
            <tr key={g.gonullu_id}>
              <td>{g.ad_soyad}</td><td>{g.uzmanlik}</td><td>{g.telefon}</td>
              <td><span className={`rozet ${g.musait_mi ? "musait" : "o4"}`}>{g.musait_mi ? "Müsait" : "Görevde"}</span></td>
              <td>
                {g.gorevler.length === 0 ? "—" : g.gorevler.map((x, i) => (
                  <div key={i} className="kucuk">
                    {x.il}/{x.ilce}: {x.gorev} ({x.baslangic_tarihi} → {x.bitis_tarihi || "sürüyor"})
                  </div>
                ))}
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </>
  );
}

function Rapor() {
  const [il, setIl] = useState("");
  const [listeler, hata1] = useVeri("/api/listeler");
  const [rows, hata2] = useVeri(`/api/rapor?il=${encodeURIComponent(il)}`);
  return (
    <>
      <h2>Eksik kaynak raporu</h2>
      <div className="kutu">
        <label>İle göre filtrele</label>
        <select value={il} onChange={(e) => setIl(e.target.value)}>
          <option value="">Tüm iller</option>
          {listeler?.iller.map((i) => <option key={i}>{i}</option>)}
        </select>
      </div>
      {rows ? <RaporTablosu satirlar={rows} /> : <Yukleniyor hata={hata1 || hata2} />}
      <p className="not">Kaynak: vw_EksikKaynak görünümü (öncelik sırasına göre).</p>
    </>
  );
}

// Ortak form davranışı: gönder, mesaj göster
function useGonder(url, sonra) {
  const [mesaj, setMesaj] = useState(null);
  const [bekliyor, setBekliyor] = useState(false);
  const gonder = async (govde) => {
    setBekliyor(true);
    setMesaj(null);
    try {
      const j = await post(url, govde);
      setMesaj({ tur: "ok", metin: j.mesaj });
      sonra?.();
      return true;
    } catch (e) {
      setMesaj({ tur: "hata", metin: "Kaydedilemedi: " + e.message });
      return false;
    } finally {
      setBekliyor(false);
    }
  };
  return [mesaj, bekliyor, gonder];
}

function IhtiyacEkle() {
  const [l, hata] = useVeri("/api/listeler");
  const [f, setF] = useState({ bolge_id: "", kaynak_turu_id: "", gereken_miktar: "", oncelik: 3 });
  const [mesaj, bekliyor, gonder] = useGonder("/api/ihtiyac");
  if (!l) return <Yukleniyor hata={hata} />;
  const ayarla = (k) => (e) => setF({ ...f, [k]: e.target.value });
  const kaydet = async (e) => {
    e.preventDefault();
    if (await gonder(f)) setF({ ...f, gereken_miktar: "" });
  };
  return (
    <>
      <h2>Yeni ihtiyaç ekle</h2>
      <form className="kutu" onSubmit={kaydet}>
        <label>Bölge</label>
        <select required value={f.bolge_id} onChange={ayarla("bolge_id")}>
          <option value="">Seçin…</option>
          {l.bolgeler.map((b) => <option key={b.bolge_id} value={b.bolge_id}>{b.il} / {b.ilce}</option>)}
        </select>
        <label>Kaynak türü</label>
        <select required value={f.kaynak_turu_id} onChange={ayarla("kaynak_turu_id")}>
          <option value="">Seçin…</option>
          {l.kaynaklar.map((k) => <option key={k.kaynak_turu_id} value={k.kaynak_turu_id}>{k.kaynak_adi} ({k.birim})</option>)}
        </select>
        <label>Gereken miktar</label>
        <input type="number" min="1" required value={f.gereken_miktar} onChange={ayarla("gereken_miktar")} />
        <label>Öncelik (1 düşük – 5 çok acil)</label>
        <input type="number" min="1" max="5" required value={f.oncelik} onChange={ayarla("oncelik")} />
        <button disabled={bekliyor}>Kaydet</button>
      </form>
      <Mesaj m={mesaj} />
    </>
  );
}

function BagisEkle() {
  const [l, hata] = useVeri("/api/listeler");
  const [son, hataSon, yenile] = useVeri("/api/bagislar");
  const [f, setF] = useState({ bagisci_id: "", kaynak_turu_id: "", miktar: "" });
  const [mesaj, bekliyor, gonder] = useGonder("/api/bagis", () => yenile());
  if (!l) return <Yukleniyor hata={hata} />;
  const ayarla = (k) => (e) => setF({ ...f, [k]: e.target.value });
  const kaydet = async (e) => {
    e.preventDefault();
    if (await gonder(f)) setF({ ...f, miktar: "" });
  };
  return (
    <>
      <h2>Yeni bağış ekle</h2>
      <form className="kutu" onSubmit={kaydet}>
        <label>Bağışçı</label>
        <select required value={f.bagisci_id} onChange={ayarla("bagisci_id")}>
          <option value="">Seçin…</option>
          {l.bagiscilar.map((b) => <option key={b.bagisci_id} value={b.bagisci_id}>{b.ad}</option>)}
        </select>
        <label>Kaynak türü</label>
        <select required value={f.kaynak_turu_id} onChange={ayarla("kaynak_turu_id")}>
          <option value="">Seçin…</option>
          {l.kaynaklar.map((k) => <option key={k.kaynak_turu_id} value={k.kaynak_turu_id}>{k.kaynak_adi} ({k.birim})</option>)}
        </select>
        <label>Miktar</label>
        <input type="number" min="1" required value={f.miktar} onChange={ayarla("miktar")} />
        <button disabled={bekliyor}>Kaydet</button>
      </form>
      <Mesaj m={mesaj} />
      <h2>Son bağışlar</h2>
      {son ? (
        <table>
          <thead>
            <tr><th>No</th><th>Bağışçı</th><th>Kaynak</th><th>Miktar</th><th>Dağıtılan</th><th>Kalan</th><th>Tarih</th></tr>
          </thead>
          <tbody>
            {son.map((r) => (
              <tr key={r.bagis_id}>
                <td>{r.bagis_id}</td><td>{r.bagisci_adi}</td><td>{r.kaynak_adi}</td>
                <td>{r.miktar} {r.birim}</td><td>{r.dagitilan}</td><td>{r.kalan}</td><td>{r.bagis_tarihi}</td>
              </tr>
            ))}
          </tbody>
        </table>
      ) : <Yukleniyor hata={hataSon} />}
    </>
  );
}

function DagitimEkle() {
  const [s, hata, yenile] = useVeri("/api/dagitim/secenekler");
  const [bagisId, setBagisId] = useState("");
  const [ihtiyacId, setIhtiyacId] = useState("");
  const [miktar, setMiktar] = useState("");
  const [oneri, setOneri] = useState(null);
  const oneriGetir = useCallback((id) => {
    setOneri(null);
    if (id) get(`/api/eslestir/${id}`).then(setOneri).catch(() => setOneri([]));
  }, []);
  const sonra = () => { yenile(); setMiktar(""); setIhtiyacId(""); oneriGetir(bagisId); };
  const [mesaj, bekliyor, gonder] = useGonder("/api/dagitim", sonra);
  const [mesajOto, bekliyorOto, gonderOto] = useGonder("/api/otomatik-dagitim", sonra);
  if (!s) return <Yukleniyor hata={hata} />;

  const bagis = s.bagislar.find((b) => String(b.bagis_id) === bagisId);
  // Seçilen bağışın kaynak türüne uyan ihtiyaçlar listelenir (kural ihlalini baştan engeller)
  const uygun = bagis ? s.ihtiyaclar.filter((i) => i.kaynak_turu_id === bagis.kaynak_turu_id) : [];
  const ihtiyac = uygun.find((i) => String(i.ihtiyac_id) === ihtiyacId);
  const enFazla = bagis && ihtiyac ? Math.min(bagis.kalan, ihtiyac.eksik) : null;

  const bagisSec = (id) => { setBagisId(id); setIhtiyacId(""); oneriGetir(id); };
  const kaydet = async (e) => {
    e.preventDefault();
    await gonder({ bagis_id: bagisId, ihtiyac_id: ihtiyacId, miktar });
  };
  return (
    <>
      <h2>Yeni dağıtım ekle</h2>
      <p className="not">
        Kurallar veri tabanındaki trigger tarafından da denetlenir: kaynak türleri aynı olmalı;
        miktar bağışın kalanını ve ihtiyacın eksiğini aşamaz.
      </p>
      <form className="kutu" onSubmit={kaydet}>
        <label>Bağış (kalan miktarı olanlar)</label>
        <select required value={bagisId} onChange={(e) => bagisSec(e.target.value)}>
          <option value="">{s.bagislar.length ? "Seçin…" : "Dağıtılmayı bekleyen bağış yok"}</option>
          {s.bagislar.map((b) => (
            <option key={b.bagis_id} value={b.bagis_id}>
              #{b.bagis_id} – {b.kaynak_adi} – {b.bagisci_adi} (kalan {b.kalan} {b.birim})
            </option>
          ))}
        </select>
        <label>İhtiyaç (aynı türden, eksiği olanlar)</label>
        <select required value={ihtiyacId} disabled={!bagis} onChange={(e) => setIhtiyacId(e.target.value)}>
          <option value="">{bagis ? (uygun.length ? "Seçin…" : "Bu türde eksik ihtiyaç yok") : "Önce bağış seçin"}</option>
          {uygun.map((i) => (
            <option key={i.ihtiyac_id} value={i.ihtiyac_id}>
              #{i.ihtiyac_id} – {i.il}/{i.ilce} (eksik {i.eksik} {i.birim}, öncelik {i.oncelik})
            </option>
          ))}
        </select>
        <label>Dağıtılacak miktar{enFazla != null && ` (en fazla ${enFazla})`}</label>
        <input type="number" min="1" max={enFazla ?? undefined} required value={miktar}
               onChange={(e) => setMiktar(e.target.value)} />
        <button disabled={bekliyor}>Kaydet</button>
      </form>
      <Mesaj m={mesaj} />

      {bagis && (
        <>
          <h2>Önerilen eşleştirme (usp_BagisEslestir)</h2>
          <p className="not">
            Skor = ihtiyaç önceliği × bölge önem düzeyi. Bağışın kalanı en yüksek skorlu ihtiyaçtan
            başlayarak paylaştırılır. Bir satıra tıklayarak formu doldurabilir ya da planın tamamını
            tek bir transaction ile uygulayabilirsiniz (usp_OtomatikDagit).
          </p>
          {!oneri ? <Yukleniyor /> : oneri.length === 0 ? (
            <p className="not">Bu bağış için uygun eksik ihtiyaç yok.</p>
          ) : (
            <>
              <table>
                <thead>
                  <tr><th>İhtiyaç</th><th>Bölge</th><th>Eksik</th><th>Öncelik</th><th>Önem</th><th>Skor</th><th>Önerilen</th></tr>
                </thead>
                <tbody>
                  {oneri.map((o) => (
                    <tr key={o.ihtiyac_id} className="tiklanir" title="Forma aktar"
                        onClick={() => { setIhtiyacId(String(o.ihtiyac_id)); setMiktar(String(o.onerilen_miktar)); }}>
                      <td>#{o.ihtiyac_id}</td><td>{o.il} / {o.ilce}</td><td>{o.eksik} {o.birim}</td>
                      <td>{o.oncelik}</td><td>{o.onem_duzeyi}</td><td><b>{o.skor}</b></td>
                      <td>{o.onerilen_miktar} {o.birim}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
              <button className="dugme" disabled={bekliyorOto} onClick={() => gonderOto({ bagis_id: bagisId })}>
                Önerinin tamamını uygula
              </button>
              <Mesaj m={mesajOto} />
            </>
          )}
        </>
      )}
    </>
  );
}

function Sorgular() {
  const [liste, hata] = useVeri("/api/sorgular");
  if (!liste) return <Yukleniyor hata={hata} />;
  return (
    <>
      <h2>Final raporu – ileri SQL sorguları</h2>
      <p className="not">
        Sorgular sql/03_ileri_sorgular.sql dosyasından okunur ve her açılışta veri tabanında yeniden
        çalıştırılır. Her biri en az üç tabloyu JOIN ile birleştirir, aggregate fonksiyon, GROUP BY ve HAVING içerir.
      </p>
      {liste.map((q) => {
        const kolonlar = q.satirlar.length ? Object.keys(q.satirlar[0]) : [];
        return (
          <section key={q.no} className="sorgu">
            <h3>Sorgu {q.no}: {q.baslik}</h3>
            <p>{q.amac}</p>
            <details><summary>SQL kodunu göster</summary><pre>{q.sql}</pre></details>
            {q.hata ? <div className="mesaj hata">{q.hata}</div> : (
              <table>
                <thead><tr>{kolonlar.map((k) => <th key={k}>{k}</th>)}</tr></thead>
                <tbody>
                  {q.satirlar.map((r, i) => (
                    <tr key={i}>{kolonlar.map((k) => <td key={k}>{String(r[k] ?? "—")}</td>)}</tr>
                  ))}
                  {q.satirlar.length === 0 && <tr><td>Sonuç yok.</td></tr>}
                </tbody>
              </table>
            )}
          </section>
        );
      })}
    </>
  );
}

const EKRANLAR = {
  ozet: Ozet, bolgeler: Bolgeler, gonulluler: Gonulluler, rapor: Rapor,
  ihtiyac: IhtiyacEkle, bagis: BagisEkle, dagitim: DagitimEkle, sorgular: Sorgular,
};

export default function App() {
  const [sayfa, setSayfa] = useState("ozet");
  const Ekran = EKRANLAR[sayfa];
  return (
    <>
      <header>
        <h1>Afet Kaynak Yönetim Sistemi</h1>
        <nav>
          {SAYFALAR.map(([k, ad]) => (
            <button key={k} className={k === sayfa ? "aktif" : ""} onClick={() => setSayfa(k)}>{ad}</button>
          ))}
        </nav>
      </header>
      <main>
        <Ekran />
      </main>
    </>
  );
}

// Flask API ile konuşan yardımcı fonksiyonlar.
export async function get(url) {
  const r = await fetch(url);
  const j = await r.json().catch(() => ({}));
  if (!r.ok) throw new Error(j.hata || "Veri alınamadı. Sunucu ve veri tabanı bağlantısını kontrol edin.");
  return j;
}

export async function post(url, body) {
  const r = await fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(body),
  });
  const j = await r.json().catch(() => ({}));
  if (!r.ok) throw new Error(j.hata || "İşlem başarısız oldu.");
  return j;
}

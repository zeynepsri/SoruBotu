"""SoruBotu API: Kullanıcının sorusunu veri setindeki en benzer soruyla eşleştirip cevabını döndürür.

Çalıştırma:  python backend/app.py
"""
import csv
import os
import string
from pathlib import Path

from flask import Flask, jsonify, request
from flask_cors import CORS
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.metrics.pairwise import cosine_similarity

VERISETI = Path(__file__).resolve().parent / "veriseti.csv"
BENZERLIK_ESIGI = 0.3
ANLASILMADI = "Üzgünüm, sorunuzu anlayamadım. Lütfen daha açık bir şekilde sorun."


def turkce_stopwords():
    """NLTK'nin Türkçe dolgu kelimeleri; paket verisi yoksa bir kez indirilir."""
    import nltk
    from nltk.corpus import stopwords

    try:
        return set(stopwords.words("turkish"))
    except LookupError:
        nltk.download("stopwords", quiet=True)
        return set(stopwords.words("turkish"))


def turkce_kucuk_harf(metin):
    """Python'un lower() fonksiyonu 'I' -> 'i' ve 'İ' -> 'i̇' yapar; Türkçede doğrusu 'ı' ve 'i'."""
    return metin.replace("I", "ı").replace("İ", "i").lower()


def veriseti_oku(yol=VERISETI):
    """';' ile ayrılmış soru-cevap dosyasını okur; eksik ya da bozuk satırları atlar."""
    sorular, cevaplar = [], []
    with open(yol, encoding="utf-8-sig", newline="") as f:
        for satir in csv.DictReader(f, delimiter=";"):
            soru = (satir.get("soru") or "").strip()
            cevap = (satir.get("cevap") or "").strip()
            if soru and cevap:
                sorular.append(soru)
                cevaplar.append(cevap)
    if not sorular:
        raise ValueError(f"Veri setinde geçerli soru bulunamadı: {yol}")
    return sorular, cevaplar


class SoruEslestirici:
    def __init__(self, sorular, cevaplar, stop_words):
        self.cevaplar = cevaplar
        self.stop_words = stop_words
        self.islenmis_sorular = [self.on_isle(s) for s in sorular]
        self.vektorlestirici = TfidfVectorizer()
        self.soru_vektorleri = self.vektorlestirici.fit_transform(self.islenmis_sorular)

    def on_isle(self, metin):
        metin = turkce_kucuk_harf(metin)
        metin = metin.translate(str.maketrans("", "", string.punctuation + string.digits))
        return " ".join(k for k in metin.split() if k not in self.stop_words)

    def cevapla(self, soru):
        """(cevap, benzerlik skoru) döndürür."""
        islenmis = self.on_isle(soru)
        benzerlikler = cosine_similarity(self.vektorlestirici.transform([islenmis]), self.soru_vektorleri)[0]
        en_iyi = int(benzerlikler.argmax())
        skor = float(benzerlikler[en_iyi])
        if skor >= BENZERLIK_ESIGI:
            return self.cevaplar[en_iyi], skor

        # Eşik altında kalırsa: en çok ortak kelimesi olan soruyu seç
        kelimeler = set(islenmis.split())
        ortak = [len(kelimeler & set(s.split())) for s in self.islenmis_sorular]
        if max(ortak, default=0) == 0:
            return ANLASILMADI, skor
        return self.cevaplar[ortak.index(max(ortak))], skor


def create_app(veriseti_yolu=VERISETI, stop_words=None):
    app = Flask(__name__)
    CORS(app)
    sorular, cevaplar = veriseti_oku(veriseti_yolu)
    eslestirici = SoruEslestirici(sorular, cevaplar,
                                  turkce_stopwords() if stop_words is None else stop_words)

    @app.get("/saglik")
    def saglik():
        return jsonify({"durum": "ok", "soru_sayisi": len(sorular)})

    @app.post("/soru")
    def soru_cevapla():
        veri = request.get_json(silent=True) or {}
        soru = str(veri.get("soru", "")).strip()
        if not soru:
            return jsonify({"hata": "Soru boş olamaz."}), 400
        cevap, skor = eslestirici.cevapla(soru)
        return jsonify({"cevap": cevap, "skor": round(skor, 3)})

    return app


if __name__ == "__main__":
    # Güvenli varsayılanlar: sadece bu bilgisayardan erişilebilir, hata ayıklama kapalı.
    # Gerçek telefonla denemek için: SORUBOTU_HOST=0.0.0.0 (sadece güvendiğiniz ağda).
    host = os.environ.get("SORUBOTU_HOST", "127.0.0.1")
    port = int(os.environ.get("SORUBOTU_PORT", "5001"))
    debug = os.environ.get("FLASK_DEBUG") == "1"
    create_app().run(host=host, port=port, debug=debug)

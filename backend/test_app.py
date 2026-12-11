"""Çalıştırma:  python -m pytest backend"""
import pytest

from app import ANLASILMADI, create_app, turkce_kucuk_harf, veriseti_oku, VERISETI

# Testlerde internetten stopword indirmemek için küçük bir liste kullanılır.
STOP = {"bir", "ve", "ne", "nedir", "mi", "mı"}


@pytest.fixture
def client():
    return create_app(stop_words=STOP).test_client()


def test_veriseti_tum_satirlari_gecerli():
    sorular, cevaplar = veriseti_oku(VERISETI)
    with open(VERISETI, encoding="utf-8-sig") as f:
        satir_sayisi = sum(1 for satir in f if satir.strip()) - 1  # başlık hariç
    assert len(sorular) == len(cevaplar) == satir_sayisi
    assert len(sorular) >= 100


def test_turkce_kucuk_harf():
    assert turkce_kucuk_harf("İŞLETİM SİSTEMİ") == "işletim sistemi"
    assert turkce_kucuk_harf("IŞIK") == "ışık"


def test_saglik(client):
    yanit = client.get("/saglik")
    assert yanit.status_code == 200
    assert yanit.get_json()["durum"] == "ok"


def test_bilinen_soru(client):
    yanit = client.post("/soru", json={"soru": "yığın nedir"})
    assert yanit.status_code == 200
    assert "LIFO" in yanit.get_json()["cevap"]


def test_buyuk_harfli_turkce_soru(client):
    yanit = client.post("/soru", json={"soru": "İŞLETİM SİSTEMİ NEDİR?"})
    assert "işletim sistemi" in turkce_kucuk_harf(yanit.get_json()["cevap"])


def test_bos_soru(client):
    assert client.post("/soru", json={"soru": "  "}).status_code == 400
    assert client.post("/soru", data="json degil").status_code == 400


def test_anlasilmayan_soru(client):
    yanit = client.post("/soru", json={"soru": "zzqx wwvy"})
    assert yanit.get_json()["cevap"] == ANLASILMADI

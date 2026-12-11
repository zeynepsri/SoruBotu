# 🤖 SoruBotu

Bilgisayar bilimleriyle ilgili sorulara Türkçe cevap veren bir sohbet botu. Arayüz **Flutter** ile, soru-cevap eşleştirmesi yapan API **Python (Flask)** ile yazıldı. Kullanıcının sorusu, 115 soruluk bilgi tabanındaki en benzer soruyla **TF-IDF** ve **cosine benzerliği** kullanılarak eşleştirilir.

**Kullanılan teknolojiler:** Flutter · Dart · Python · Flask · scikit-learn · NLTK

<img src="docs/ekran-goruntusu.png" alt="SoruBotu ekran görüntüsü" width="320">

---

## Nasıl çalışır?

```mermaid
flowchart LR
    A[Flutter arayüzü<br/>lib/arayuz.dart] -- "POST /soru<br/>{soru}" --> B[Flask API<br/>backend/app.py]
    B --> C[Ön işleme<br/>küçük harf, noktalama,<br/>dolgu kelimeler]
    C --> D[TF-IDF vektörü]
    D --> E[Cosine benzerliği<br/>115 soruyla]
    E -- "skor ≥ 0,3" --> F[En benzer sorunun cevabı]
    E -- "skor < 0,3" --> G[En çok ortak kelimesi<br/>olan sorunun cevabı]
    F --> A
    G --> A
```

1. Kullanıcı soruyu yazar, Flutter uygulaması soruyu API'ye gönderir.
2. API soruyu Türkçeye uygun şekilde küçük harfe çevirir ("İ" → "i", "I" → "ı"), noktalama ve rakamları siler, "ve", "bir" gibi dolgu kelimeleri çıkarır.
3. Soru TF-IDF vektörüne dönüştürülür ve `backend/veriseti.csv` içindeki tüm sorularla karşılaştırılır.
4. Benzerlik 0,3'ün üzerindeyse en benzer sorunun cevabı döner. Değilse en çok ortak kelimeye sahip soru seçilir. Hiç ortak kelime yoksa bot soruyu anlamadığını söyler.

---

## Kurulum ve çalıştırma

İki parçayı ayrı terminallerde çalıştırmanız gerekir: önce API, sonra uygulama.

### 1. API (Python 3.10+)

```bash
cd backend
python -m venv .venv
.venv\Scripts\activate          # macOS/Linux: source .venv/bin/activate
pip install -r requirements.txt
python app.py
```

API varsayılan olarak `http://127.0.0.1:5001` adresinde, sadece bu bilgisayardan erişilebilir şekilde açılır. Çalıştığını kontrol etmek için tarayıcıda `http://127.0.0.1:5001/saglik` adresini açabilirsiniz.

| Ortam değişkeni | Varsayılan | Açıklama |
| --- | --- | --- |
| `SORUBOTU_HOST` | `127.0.0.1` | Gerçek bir telefondan bağlanmak için `0.0.0.0` yapın (sadece güvendiğiniz ağda) |
| `SORUBOTU_PORT` | `5001` | API portu |
| `FLASK_DEBUG` | kapalı | Geliştirirken `1` yapılabilir; açıkken API'yi ağa açmayın |

### 2. Flutter uygulaması

```bash
flutter pub get
flutter run
```

Uygulama API adresini platforma göre otomatik seçer: Android emülatöründe `http://10.0.2.2:5001`, diğer platformlarda `http://127.0.0.1:5001`. Farklı bir adres için:

```bash
flutter run --dart-define=API_URL=http://192.168.1.20:5001
```

---

## API

| Metot | Yol | Gövde | Yanıt |
| --- | --- | --- | --- |
| `GET` | `/saglik` | — | `{"durum": "ok", "soru_sayisi": 115}` |
| `POST` | `/soru` | `{"soru": "Yığın nedir?"}` | `{"cevap": "...", "skor": 0.87}` |

Boş ya da JSON olmayan bir istek `400` ve `{"hata": "Soru boş olamaz."}` döndürür.

---

## Bilgi tabanını genişletmek

Sorular `backend/veriseti.csv` dosyasında, `;` ile ayrılmış iki sütun halinde durur:

```
soru;cevap
Yığın (stack) nedir?;Yığın (stack), son giren ilk çıkar (LIFO) mantığıyla çalışan bir veri yapısıdır.
```

Yeni bir satır ekleyip API'yi yeniden başlatmanız yeterli. Cevap metninde `;` kullanmayın. Eksik ya da bozuk satırlar yüklenirken atlanır; testler de her satırın geçerli olduğunu kontrol eder.

Mevcut 115 soru şu konuları kapsıyor: algoritmalar ve karmaşıklık, sıralama ve arama, veri yapıları, programlama dilleri, nesne yönelimli programlama, işletim sistemleri, bilgisayar donanımı, ağlar, veritabanları ve SQL, yazılım mühendisliği, yapay zekâ ve güvenlik.

---

## Testler

```bash
# API testleri
cd backend
python -m pytest

# Flutter testleri (proje kökünde)
flutter test
```

API testleri veri setinin geçerliliğini, Türkçe büyük/küçük harf dönüşümünü, bilinen ve anlaşılmayan soruları ve boş istekleri kontrol eder. Flutter testleri sahte bir API ile karşılama mesajını, soru gönderip cevap almayı ve boş mesajın gönderilmemesini kontrol eder.

---

## Proje yapısı

```
SoruBotu/
├── backend/
│   ├── app.py              # Flask API ve soru eşleştirme
│   ├── veriseti.csv        # 115 soru-cevap çifti
│   ├── test_app.py         # API testleri (pytest)
│   └── requirements.txt
├── lib/
│   ├── main.dart           # Uygulamanın giriş noktası
│   ├── arayuz.dart         # Sohbet ekranı
│   └── api_servisi.dart    # API ile iletişim, adres ayarı
├── test/
│   └── widget_test.dart    # Arayüz testleri
├── assets/images/          # Bot ve kullanıcı avatarları
├── docs/                   # Ekran görüntüsü
└── pubspec.yaml
```

---

## Sınırlamalar ve geliştirme fikirleri

- Bot yalnızca bilgi tabanındaki sorulara cevap verebilir; yeni bilgi üretemez.
- TF-IDF kelimelerin anlamını bilmez: "sıralama" ile "sort" farklı kelimeler sayılır. Cümle embedding modelleri ile eşleştirme denenebilir.
- Sohbet geçmişi uygulama kapanınca silinir.

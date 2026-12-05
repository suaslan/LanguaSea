# LanguaSea Backend – Flutter için API Rehberi

Bu rehber Flutter ekranlarını backend'e bağlarken gereken her şeyi tek yerde toplar:
adresler, gönderilecek veri, gelen cevap ve hata durumlarında ekranda ne gösterileceği.

> Canlı ve her zaman güncel liste: sunucu çalışırken **http://127.0.0.1:8001/docs**
> (bütün endpoint'ler burada denenebilir).

---

## 1. Genel kurallar

### Sunucu adresi
| Nerede çalışıyor | Base URL |
|---|---|
| Windows'ta Flutter (web/desktop) | `http://127.0.0.1:8001` |
| Android emülatörü | `http://10.0.2.2:8001` (emülatörde `127.0.0.1` telefonun kendisidir) |
| Gerçek telefon (aynı Wi-Fi) | `http://<bilgisayarın IP adresi>:8001` (sunucu `--host 0.0.0.0` ile başlatılmalı) |

Base URL'yi koda gömmeyin; `flutter_dotenv` ile `.env` dosyasından okuyun (ör. `API_BASE_URL`).

### Kimlik doğrulama (her istekte)
Flutter veritabanına **doğrudan bağlanmaz** (README 3.1). Kullanıcı Supabase Auth ile giriş yapar,
Flutter her isteğe Supabase'in verdiği token'ı ekler:

```dart
final token = Supabase.instance.client.auth.currentSession?.accessToken;

final response = await http.get(
  Uri.parse('$baseUrl/profile/me'),
  headers: {
    'Authorization': 'Bearer $token',
    'Content-Type': 'application/json',
  },
);
final data = jsonDecode(utf8.decode(response.bodyBytes)); // Türkçe karakterler için utf8.decode
```

- Adreslerde kullanıcı numarası **yoktur**; backend kullanıcıyı token'dan tanır (`/profile/me` gibi).
- Token yaklaşık 1 saat geçerlidir; `supabase_flutter` süresi dolmadan kendisi yeniler.
  Yine de **401** gelirse kullanıcıyı giriş ekranına yönlendirin.

### Hata kodları ve ekranda gösterilecekler
Bütün hatalarda cevap `{"detail": "..."}` biçimindedir. `detail` metni Türkçedir ve çoğu zaman
kullanıcıya doğrudan gösterilebilir.

| Kod | Anlamı | Flutter ne yapmalı |
|---|---|---|
| 200 / 201 | Başarılı | Normal akış |
| 401 | Giriş yok / oturum süresi doldu / geçersiz token | Giriş ekranına yönlendir |
| 404 | Kayıt yok | `GET /profile/me`'de: **onboarding ekranını aç**. Diğerlerinde: "Bulunamadı" |
| 409 | Durum uygun değil (ör. bitmiş testin sorularını istemek) | Kullanıcıyı ilgili ekrana geri götür |
| 422 | Gönderilen veri hatalı (ör. yazı 400 kelimeden uzun) | `detail` mesajını formun altında göster |
| 429 | Günlük Writing hakkı doldu | `detail` mesajını göster, gönder düğmesini kapat |
| 503 | Yapay zekâ veya kimlik servisi şu an cevap vermiyor | "Şu an değerlendirilemedi, biraz sonra tekrar dene" + **yazıyı silme**, tekrar dene düğmesi |
| 500 | Beklenmeyen sunucu hatası | Genel hata mesajı; backend'e haber ver |

---

## 2. Profil (onboarding)

### `GET /profile/me` – profili getir
Uygulama açılışında çağrılır. **404 gelirse onboarding ekranı açılır.**

Cevap (200):
```json
{
  "learning_goals": ["daily", "business"],
  "daily_minutes": 30,
  "preferred_language": "tr",
  "self_assessed_level": "B1",
  "created_at": "2026-12-05T10:00:00+00:00",
  "updated_at": "2026-12-05T10:00:00+00:00"
}
```

### `PUT /profile/me` – profili kaydet / güncelle
Onboarding ve ayarlar ekranı aynı adresi kullanır.

İstek:
```json
{
  "learning_goals": ["daily", "business"],
  "daily_minutes": 30,
  "preferred_language": "tr",
  "self_assessed_level": "B1"
}
```

| Alan | Kural |
|---|---|
| `learning_goals` | En az 1 tane; değerler: `daily`, `business`, `academic`, `general` |
| `daily_minutes` | 5–240 |
| `preferred_language` | `tr` veya `en` (varsayılan `tr`) |
| `self_assessed_level` | `A1`…`C2` veya `null` ("bilmiyorum"); isteğe bağlı |

Cevap (200): kaydedilen profil (`GET` ile aynı biçim).

### `GET /profile/me/levels` – şu anki beceri seviyeleri
```json
{ "levels": [ { "skill": "grammar", "current_level": "B1", "source": "assessment", "updated_at": "..." } ] }
```
Test hiç çözülmediyse `levels` boş liste gelir.

> Not: Veritabanında CEFR kodları (A1–C2) tutulur. "Sığ Sular" gibi tema isimleri **sadece Flutter'da**
> gösterilir (A1 → ..., C2 → ...).

---

## 3. Seviye testi

Akış: **başlat → soruları al → cevapları gönder → bitir → sonuç**

### `POST /assessments` – testi başlat
Gövde yok. Cevap (201):
```json
{ "session_id": 12, "status": "in_progress", "started_at": "..." }
```

### `GET /assessments/{session_id}/questions` – sorular ve okuma metinleri
```json
{
  "session_id": 12,
  "passages": [ { "id": 1, "level": "A1", "title": "...", "body": "..." } ],
  "questions": [
    { "id": 101, "skill": "grammar", "level": "A1", "prompt": "She ___ a teacher.",
      "options": ["is", "are", "am", "be"], "passage_id": null }
  ]
}
```
- 54 soru: 3 beceri (`grammar`, `vocabulary`, `reading`) × 6 seviye × 3 soru.
- Reading sorularında `passage_id` doludur; metni `passages` listesinden bulun.
- **Doğru cevap gönderilmez**; doğruluğa backend karar verir.
- **"Bilmiyorum" şıkkı listede yoktur, Flutter her sorunun sonuna kendisi ekler.**

### `POST /assessments/{session_id}/answers` – cevapları kaydet
Tek tek ya da toplu gönderilebilir. Aynı soru tekrar gönderilirse eski cevabın yerine geçer.
```json
{
  "answers": [
    { "question_id": 101, "selected_option": 0, "response_time_ms": 4200 },
    { "question_id": 102, "selected_option": null, "response_time_ms": 3000 }
  ]
}
```
- `selected_option`: 0–3 (şıkkın sırası). **"Bilmiyorum" seçildiyse `null`** (yanlış sayılır).
- `response_time_ms`: soruda geçen süre (isteğe bağlı ama gönderin; ileride analiz için).

Cevap: `{ "session_id": 12, "saved": 2 }`

### `POST /assessments/{session_id}/finish` – testi bitir
Cevaplanmamış sorular yanlış sayılır. Cevap:
```json
{
  "session_id": 12, "status": "completed",
  "results": [ { "skill": "grammar", "estimated_level": "B1", "correct_count": 11, "total_count": 18 } ]
}
```

### `GET /assessments/{session_id}/result` – sonucu tekrar getir
Bitmemiş testte **409**. Cevapta `note` alanı var; sonuç ekranında gösterilmeli:
"Tahmini CEFR düzeyidir; resmî bir sınav sonucu veya sertifika değildir." (README 4.7)

---

## 4. Writing Assistant

### `GET /writing/tasks` – yazma görevleri
Kullanıcının seviyesindeki görevleri verir. Başka seviye için: `GET /writing/tasks?level=B1`.
Profil yoksa **404**.
```json
{
  "level": "B2",
  "tasks": [
    { "id": 7, "level": "B2", "title": "Uzaktan çalışma: artılar ve eksiler",
      "instructions": "Some companies now let their employees work from home...",
      "min_words": 120, "max_words": 220 }
  ]
}
```
- `title` Türkçe (listede gösterilir), `instructions` İngilizce (yazma ekranında gösterilir).
- Yazma ekranında canlı kelime sayacı önerilir: `min_words`–`max_words` aralığı.

### `POST /writing/submissions` – yazıyı değerlendir
```json
{ "task_id": 7, "body": "Nowadays many companies lets their employees..." }
```
- Serbest yazı için `"task_id": null` (ya da alanı hiç göndermeyin).
- Cevap **5–15 saniye** sürebilir → yükleniyor göstergesi gösterin, gönder düğmesini kilitleyin.
  İstek zaman aşımını en az **90 saniye** yapın.

Cevap (201):
```json
{
  "submission_id": 3,
  "created_at": "2026-12-05T13:35:06+00:00",
  "level": "B2",
  "word_count": 120,
  "scores": {
    "grammar": 2, "vocabulary": 3, "mechanics": 4,
    "sentence_structure": 3, "coherence": 4, "task_completion": 4
  },
  "errors": [
    {
      "criterion": "grammar",
      "topic": "present simple",
      "original": "companies lets",
      "correction": "companies let",
      "explanation": "Çoğul özneyle present simple fiilinde -s eklenmez.",
      "alternative": "many companies let their employees",
      "grammar_note": {
        "topic": "present simple",
        "title": "Geniş zaman (present simple)",
        "rule": "Alışkanlıkları ve genel doğruları anlatır; he/she/it ile fiile -s eklenir...",
        "examples": ["She works in a bank.", "..."],
        "common_mistake": "❌ She work every day. ✅ She works every day.",
        "source": "LanguaSea ekibi"
      }
    }
  ],
  "summary": "Metin konuyu anlaşılır şekilde ele alıyor...",
  "remaining_today": 19,
  "level_change": null
}
```

| Alan | Ekranda |
|---|---|
| `scores` | 6 ölçüt, her biri 1–5. Serbest yazıda `task_completion` = `null` → o satırı gizleyin |
| `errors[].original` → `correction` | Hata kartı: üstü çizili orijinal → düzeltme |
| `errors[].explanation` | Kartın altında kısa Türkçe açıklama |
| `errors[].alternative` | Varsa "Daha doğal:" başlığıyla; `null` olabilir |
| `errors[].topic` | Varsa küçük etiket (ör. "present simple"); `null` olabilir |
| `errors[].grammar_note` | **Ekibin doğruladığı kural anlatımı (RAG).** Varsa kartta açılır bir "📘 Kuralı gör" bölümü: `title`, `rule`, `examples`, `common_mistake`. Konusu olmayan hatalarda `null` → bölümü gizleyin |
| `summary` | Genel yorum (Türkçe) |
| `remaining_today` | "Bugün 19 hakkın kaldı" |
| `level_change` | Genelde `null`. Seviye değiştiyse `{"from": "B1", "to": "B2"}` → kutlama mesajı ("Yazma seviyen B2'ye yükseldi 🎉"); düşüşte nazik bir dil ("Seviyeni B1'e ayarladık, birlikte güçlendirelim"). Kural: aynı seviyedeki son 5 yazının ortalaması ≥ 4.0 → artış, ≤ 2.0 → düşüş. |

Ölçüt adlarının Türkçesi:

| Anahtar | Türkçe |
|---|---|
| `grammar` | Dil bilgisi |
| `vocabulary` | Kelime seçimi ve çeşitliliği |
| `mechanics` | Yazım ve noktalama |
| `sentence_structure` | Cümle yapısı |
| `coherence` | Tutarlılık ve akıcılık |
| `task_completion` | Göreve uygunluk |

İpucu: `original` metni kullanıcının yazısında birebir geçer; yazının içinde vurgulamak için kullanılabilir.

Hatalar:
| Kod | Durum |
|---|---|
| 404 | `task_id` geçersiz ya da profil yok |
| 422 | Boş yazı ya da kelime sınırı aşıldı (`detail` mesajında sınır yazıyor) |
| 429 | Günlük 20 yazı hakkı doldu; Türkiye saatiyle 00:00'da yenilenir |
| 503 | Yapay zekâ cevap vermedi → yazıyı silmeyin, "tekrar dene" |

### Gizlilik bilgilendirmesi (README 10.3) – zorunlu
Yazma ekranında, ilk gönderimden önce kısa bir bilgi metni gösterilmeli. Öneri:
> "Yazın, değerlendirilmek üzere yapay zekâ servisine (Anthropic Claude) gönderilir. Adın,
> e-posta adresin gibi kişisel bilgiler gönderilmez. Lütfen yazına kişisel bilgi ekleme."

---

## 5. Gelişim paneli

### `GET /progress/me`
```json
{
  "levels": [ { "skill": "grammar", "current_level": "B1", "source": "assessment", "updated_at": "..." } ],
  "weak_topics": ["past simple", "present perfect"],
  "topics": [
    { "skill": "grammar", "topic": "past simple", "mastery": 0.4, "observations": 1, "enough_data": false }
  ],
  "writing": {
    "total": 1,
    "last_7_days": 1,
    "average_scores_30_days": { "grammar": 2.0, "vocabulary": 3.0, "mechanics": 4.0,
      "sentence_structure": 3.0, "coherence": 4.0, "task_completion": 4.0 },
    "recent": [
      { "id": 3, "created_at": "...", "task_id": 7, "task_title": "Uzaktan çalışma: artılar ve eksiler",
        "word_count": 120, "level": "B2", "average_score": 3.2, "error_count": 8 }
    ]
  },
  "vocabulary": { "learning": 1, "strengthened": 0, "review_needed": 1, "due_now": 1,
    "reviews_last_7_days": 2, "recall_rate_7_days": 0.5 }
}
```

| Alan | Ekranda |
|---|---|
| `levels` | Beceri kartları (A1–C2 → tema isimleri) |
| `weak_topics` | "Çalışman önerilen konular" (en fazla 3) |
| `topics[].mastery` | 0–1 arası ilerleme çubuğu (%40 gibi) |
| `topics[].enough_data` | **`false` ise yüzde yerine "Henüz yeterli veri yok"** yazın (README 8.2: veri yetersizken kesin iddia yok) |
| `writing.average_scores_30_days` | 6 ölçütlü grafik; hiç yazı yoksa `null` → "Henüz yazı yok" |
| `writing.recent` | Son yazılar listesi ve ortalama puan eğilimi (en yeni önce) |
| `vocabulary.due_now` | "Bugün 5 kelime seni bekliyor" (ana panel, README 8.1) |
| `vocabulary.recall_rate_7_days` | Son 7 günde hatırlama oranı (0.5 → %50); `null` ise "Henüz tekrar yok" |

---

## 6. Kelime tekrarı

Kart akışı: `GET /vocabulary/review` → her kart için `POST /vocabulary/reviews` → liste bitince tekrar `GET`.

### `GET /vocabulary/review` – bugünkü kartlar
```json
{
  "level": "B2",
  "due": [ { "id": 31, "word": "remote", "meaning_tr": "uzaktan, uzak", "part_of_speech": "adjective",
             "pronunciation": "/rɪˈməʊt/", "example": "Many companies now offer remote work.",
             "level": "B2", "context": "business", "status": "learning", "step": 1, "next_review_at": "..." } ],
  "new": [ { "id": 32, "word": "negotiate", "...": "...", "status": "new" } ]
}
```
- `due`: tekrar zamanı gelmiş kelimeler (önce bunlar gösterilsin). `new`: bugünkü yeni kelimeler (günde en fazla 5).
- İkisi de boşsa: "Bugünkü tekrarların bitti 🎉".
- Kart önü: `word` + `pronunciation`. Kart arkası: `meaning_tr`, `part_of_speech`, `example`.

### `POST /vocabulary/reviews` – kart cevabı
```json
{ "item_id": 31, "result": "easy", "response_time_ms": 2500 }
```
| `result` | Düğme | Sonuç |
|---|---|---|
| `easy` | Kolay | Bir sonraki aralık (1 → 3 → 7 → 14 → 30 gün) |
| `hard` | Zorlandım | Aynı aralık |
| `forgot` | Hatırlamadım | 1 güne döner, durum "Tekrar gerekli" |

Cevap: `{ "item_id": 31, "status": "learning", "step": 1, "next_review_at": "...", "correct_count": 1, "wrong_count": 0, "days_until_review": 3 }`
→ Kart sonrası küçük bilgi: "3 gün sonra tekrar göreceksin".

### `GET /vocabulary/items?level=B1` – kelime havuzu
Seviye verilmezse kullanıcının seviyesi. Her kelimede `in_my_list` (kişisel listede mi) var.

### `POST /vocabulary/{item_id}/add` – kişisel listeye ekle (201)
Eklenen kelime hemen tekrar kartlarında çıkar. Olmayan kelime: 404.

### `GET /vocabulary/me` – kişisel liste
```json
{ "counts": { "new": 1, "learning": 1, "strengthened": 0, "review_needed": 1 }, "words": [ { "...": "..." } ] }
```

| `status` | Türkçe (README 7.3) |
|---|---|
| `new` | Yeni |
| `learning` | Öğreniliyor |
| `strengthened` | Güçlendi |
| `review_needed` | Tekrar gerekli |

---

## 7. Sık karşılaşılan sorunlar

| Sorun | Çözüm |
|---|---|
| Android emülatöründe bağlantı hatası | Base URL `10.0.2.2:8001` olmalı; Android'de `http` için `usesCleartextTraffic` izni gerekebilir |
| Türkçe karakterler bozuk | `jsonDecode(utf8.decode(response.bodyBytes))` kullanın |
| Her istekte 401 | `Authorization: Bearer <token>` başlığını ve `Bearer` sonrası boşluğu kontrol edin |
| Writing isteği zaman aşımına uğruyor | İstemci zaman aşımını en az 90 sn yapın |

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
| 403 | Kalıcı AI izni yok (Writing) | "Profil > Gizlilik bölümünden izin verebilirsin" + profil ayarlarına git düğmesi |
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
  "allow_ai_writing_evaluation": null,
  "created_at": "2026-12-05T10:00:00+00:00",
  "updated_at": "2026-12-05T10:00:00+00:00",
  "assessment_completed": false
}
```
`assessment_completed`: seviye testi tamamlandı mı? `false` ise açılışta seviye testi ekranı açılır.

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

### `PUT /profile/me/ai-writing-consent` – kalıcı AI izni (README 10.3)
```json
{ "allow_ai_writing_evaluation": true }
```
- `allow_ai_writing_evaluation`: `null` = henüz karar verilmedi, `false` = kapalı, `true` = izin verildi.
- İzin `true` değilse `POST /writing/submissions` **403** verir ve yapay zekâ hiç çağrılmaz.
- Profil ekranındaki "AI ile yazma değerlendirmesi" anahtarı bunu kullanır; kullanıcı izni istediği zaman geri alabilir.
- Cevap (200): güncel profil. Profil yoksa 404.

### `GET /profile/me/levels` – şu anki beceri seviyeleri
```json
{ "levels": [ { "skill": "grammar", "current_level": "B1", "source": "assessment", "updated_at": "..." } ] }
```
Test hiç çözülmediyse `levels` boş liste gelir.

### `DELETE /profile/me/data?confirm=true` – "Verilerimi sil" (README 10.1, 10.2)
Giriş yapan kullanıcının **bütün öğrenme verisini kalıcı olarak** siler: profil, seviye testi cevapları ve
sonuçları, beceri seviyeleri, yazılar ve hataları, kelime listesi ve tekrar geçmişi, alıştırma cevapları, konu
ustalıkları. Başarılıysa **204** (gövde yok). `confirm=true` yoksa **422** (yanlışlıkla çağrılmasın).
- Ekranda önce onay penceresi gösterin ("Bu işlem geri alınamaz"). Giriş hesabı (e-posta) silinmez.
- Başarılı olunca oturumu kapatın ve giriş ekranına dönün; tekrar giriş yapan kullanıcı onboarding'den başlar.
- Uygulamadaki karşılığı: profil ekranı → "Verilerimi sil".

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
- Profil yoksa **409** ("Seviye testinden önce onboarding'i tamamla").
- Test daha önce tamamlandıysa **409**: seviye testi bir kez çözülür, sonrasında seviye pratikle güncellenir.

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

**Öncelikli gelişim alanları (README 4.5):** hem `finish` hem `result` cevabında `focus` alanı gelir:
```json
"focus": { "skills": ["reading"], "weak_topics": ["past simple", "verb be"] }
```
`skills`: en düşük seviyedeki beceriler (hepsi aynı seviyedeyse boş liste). `weak_topics`: öğrenen modelin zayıf
grammar konuları (yeterli veri yoksa boş). İkisi de boşsa "Öncelikli gelişim alanların" kutusu gösterilmez.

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

### `GET /writing/tasks/{task_id}` – tek görev
Aynı alanlar (`id`, `level`, `title`, `instructions`, `min_words`, `max_words`). Olmayan görev: 404.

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
  "level_change": null,
  "level_progress": { "level": "B2", "count": 1, "needed": 5 }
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
| `level_change` | Genelde `null`. Seviye değiştiyse `{"from": "B1", "to": "B2"}` → kutlama mesajı ("Yazma seviyen B2'ye yükseldi 🎉"); düşüşte nazik bir dil ("Seviyeni B1'e ayarladık, birlikte güçlendirelim"). Kural: aynı seviyedeki son 5 yazının ortalaması ≥ 4.0 → artış, ≤ 2.0 → düşüş. Kullanıcının seviyesinden zor görevler seviyeyi artırabilir ama düşürmez; kolay görevler değiştirmez. |
| `level_progress` | Seviye güncellemesi için kaç yazı birikti: "B2 düzeyinde 1/5 yazı" |
| `level` | Yazının değerlendirildiği seviye: görev seçildiyse **görevin**, serbest yazıda kullanıcının seviyesi |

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
| 403 | Kalıcı AI izni yok (`allow_ai_writing_evaluation` `true` değil) |
| 404 | `task_id` geçersiz ya da profil yok |
| 422 | Boş yazı ya da görevin `min_words`–`max_words` aralığı dışında (`detail` mesajında sınır yazıyor) |
| 429 | Günlük 20 yazı hakkı doldu; Türkiye saatiyle 00:00'da yenilenir |
| 503 | Yapay zekâ cevap vermedi → yazıyı silmeyin, "tekrar dene" |

### `GET /writing/submissions` – önceki yazılar
En yeni önce, en fazla 50 yazı:
```json
{ "submissions": [ { "id": 3, "task_id": 7, "task_title": "Uzaktan çalışma: artılar ve eksiler",
    "level": "B2", "word_count": 120, "created_at": "...", "average_score": 3.2, "error_count": 8 } ] }
```
Serbest yazıda `task_id` ve `task_title` `null`.

### `GET /writing/submissions/{submission_id}` – bir yazının geri bildirimi
`POST /writing/submissions` cevabıyla aynı alanlar (`scores`, `errors` + `grammar_note`, `summary`…) ve ek olarak
`body` (yazının metni), `task_id`, `task_title`. `remaining_today` ve `level_change` bu cevapta yok.
Başkasının yazısı ya da olmayan yazı: 404.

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
    "last_30_days": 1,
    "errors_last_30_days": 8,
    "daily_last_7_days": [ { "day": "2026-12-08", "count": 1, "average_score": 3.2 } ],
    "average_scores_30_days": { "grammar": 2.0, "vocabulary": 3.0, "mechanics": 4.0,
      "sentence_structure": 3.0, "coherence": 4.0, "task_completion": 4.0 },
    "recent": [
      { "id": 3, "created_at": "...", "task_id": 7, "task_title": "Uzaktan çalışma: artılar ve eksiler",
        "word_count": 120, "level": "B2", "average_score": 3.2, "error_count": 8 }
    ]
  },
  "vocabulary": { "total": 3, "new": 1, "learning": 1, "strengthened": 0, "review_needed": 1, "due_now": 1,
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
| `writing.daily_last_7_days` | Son 7 gün grafiği (Türkiye günleri; 7 satır). Yazı olmayan günde `average_score` = `null` → boşluk |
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
- `new` kelimeleri kullanıcının öğrenme hedefine göre sıralanır (README 2.3, 5.5): hedefe uyan kelimeler
  (`context`: `business`, `academic`, `daily`) önce, sonra `general`, en sona seçilmeyen hedefler gelir. Seviye
  filtresi değişmez. Sadece "genel" hedefi seçen kullanıcıda sıra düzdür.
- İkisi de boşsa: "Bugünkü tekrarların bitti 🎉".
- Kart önü: `word` + `pronunciation`. Kart arkası: `meaning_tr`, `part_of_speech`, `example`.
  Uygulamada kelime türü Türkçe etiketle gösterilir (ör. "sıfat (adjective)").

### `POST /vocabulary/reviews` – kart cevabı
```json
{ "item_id": 31, "result": "easy", "response_time_ms": 2500 }
```
| `result` | Düğme | Sonuç |
|---|---|---|
| `easy` | Kolay | Bir sonraki aralık (1 → 3 → 7 → 14 → 30 gün) |
| `hard` | Zorlandım | Aynı aralık |
| `forgot` | Hatırlamadım | 1 güne döner, durum "Tekrar gerekli" |

Cevap: `{ "item_id": 31, "status": "learning", "step": 1, "next_review_at": "...", "correct_count": 1, "wrong_count": 0, "days_until_review": 3, "level_change": null }`
→ `level_change`: son 10 farklı kelimeye göre Vocabulary seviyesi değiştiyse `{"from": "A1", "to": "A2"}`.
→ Kart sonrası küçük bilgi: "3 gün sonra tekrar göreceksin".

### `GET /vocabulary/items?level=B1` – kelime havuzu
Seviye verilmezse kullanıcının seviyesi; **bütün seviyeler için `level=all`** ("Tümü" filtresi bunu göndermeli). Her kelimede `in_my_list` (kişisel listede mi) ve
`my_status` (listedeyse durumu, değilse `null`) var.

### `POST /vocabulary/{item_id}/add` – kişisel listeye ekle (201)
Eklenen kelime hemen tekrar kartlarında çıkar. Olmayan kelime: 404.

### `DELETE /vocabulary/{item_id}` – kişisel listeden çıkar (204)
Kelime artık tekrar kartlarında çıkmaz; geçmiş tekrarlar silinmez. Listede olmayan kelime: 404.

### `GET /vocabulary/history?limit=50` – son tekrarlar
```json
{ "reviews": [ { "id": 1, "item_id": 31, "word": "remote", "result": "easy", "step_before": 0,
    "step_after": 1, "response_time_ms": 2500, "reviewed_at": "..." } ] }
```
`limit` 1–200 (varsayılan 50).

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

## 7. Grammar Coach (README 6.3)

> Flutter veri katmanı hazır: `lib/features/grammar/` → `grammarCoachProvider(konu)`, `GrammarRepository.submitPractice`.

### `GET /grammar/coach` – zayıf konu için anlatım + alıştırma + görev
Konu verilmezse öğrenen modelin en zayıf grammar konusu seçilir. Başka konu: `GET /grammar/coach?topic=past%20simple`.
```json
{
  "topic": "past simple",
  "reason": "weak_topic",
  "message": null,
  "weak_topics": ["past simple", "present perfect"],
  "topics": ["verb be", "present simple", "..."],
  "explanation": { "topic": "past simple", "title": "Geçmiş zaman (past simple)", "rule": "...",
                   "examples": ["..."], "common_mistake": "...", "source": "LanguaSea ekibi" },
  "mastery": { "mastery": 0.4, "observations": 6, "enough_data": true },
  "questions": [ { "id": 201, "level": "A2", "topic": "past simple", "prompt": "I ___ my grandmother yesterday.",
                   "options": ["visit", "visited", "visiting", "have visit"] } ],
  "suggested_task": { "id": 5, "level": "B1", "title": "...", "min_words": 80, "max_words": 150 }
}
```
| Alan | Ekranda |
|---|---|
| `reason` | `weak_topic` (sistem seçti) · `chosen` (kullanıcı seçti) · `not_enough_data` → `topic` = `null`; "Henüz yeterli veri yok" + `topics` listesinden konu seçtir |
| `explanation` | Kısa konu anlatımı ve örnekler. `null` ise `message`'ı göster (kural uydurulmaz, README 6.3 adım 6) |
| `questions` | Kontrollü alıştırma (en fazla 5). **Doğru cevap gelmez.** Her soruya "Bilmiyorum" ekleyin |
| `suggested_task` | "Şimdi bu konuyu bir yazıda kullan" → yazma görevi sayfasına git |
| `mastery` | Konu ustalığı; `null` ya da `enough_data: false` ise yüzde yerine "Henüz yeterli veri yok" |

### `POST /grammar/practice` – alıştırma cevapları
```json
{ "answers": [ { "question_id": 201, "selected_option": 1, "response_time_ms": 3000 },
               { "question_id": 202, "selected_option": null } ] }
```
`selected_option: null` = "Bilmiyorum" (yanlış sayılır). Cevap:
```json
{ "correct_count": 1, "total_count": 2,
  "results": [ { "question_id": 201, "is_correct": true, "correct_option": 1, "explanation": "..." } ],
  "mastery": [ { "topic": "past simple", "mastery": 0.45, "observations": 8, "enough_data": true } ] }
```
Doğru şık ve açıklama **cevap gönderildikten sonra** gelir. Seviye testi sorusu gönderilirse 422.

`POST /grammar/practice` cevabında ayrıca `level_change` var: kullanıcının seviyesindeki son 6 farklı
soruda en az 5 doğru → bir basamak artış, en çok 1 doğru → düşüş. Değişmediyse `null`.

---

## 7b. Reading alıştırması

### `GET /reading/practice` – okuma metni ve soruları
Seviye verilmezse kullanıcının Reading seviyesi (`?level=B1` ile seçilebilir). Her istekte önce hiç
çözülmemiş metin gelir; hepsi çözüldüyse en eski çözülen tekrar gelir.
```json
{
  "level": "A2",
  "passage": { "id": 9, "level": "A2", "title": "A New Neighbour", "body": "Last month, ..." },
  "questions": [ { "id": 301, "level": "A2", "topic": "detail", "prompt": "Why did Maria...?",
                   "options": ["...", "...", "...", "..."] } ],
  "message": null
}
```
Metin yoksa `passage` `null`, `questions` boş, `message` dolu gelir → mesajı gösterin.

### `POST /reading/practice` – cevaplar
İstek ve cevap `POST /grammar/practice` ile **aynı** (`results`, `mastery`, `level_change`).

---

## 8. Günlük plan (README 5.6, 8.1)

> Flutter veri katmanı hazır: `lib/features/plan/` → `dailyPlanProvider` (görev bitince `ref.invalidate(dailyPlanProvider)`).

### `GET /plan/today`
```json
{
  "daily_minutes": 30, "planned_minutes": 30, "completed_count": 1,
  "tasks": [
    { "type": "vocabulary", "minutes": 8, "title": "Kelime tekrarı", "done": true, "done_count": 8, "target": 8 },
    { "type": "grammar", "minutes": 8, "topic": "past simple", "title": "Grammar alıştırması",
      "done": false, "done_count": 1, "target": 3 },
    { "type": "writing", "minutes": 14, "title": "Yazma pratiği", "done": false, "done_count": 0, "target": 1 }
  ]
}
```
- Ana sayfada "Bugünün planı" kartı. `type` → ekran: `vocabulary` → kelime kartları, `grammar` → `GET /grammar/coach`
  (`topic` varsa o konu), `writing` → yazma görevleri.
- `done_count` / `target` → ilerleme çubuğu. Plan her istekte yeniden hesaplanır; görev bitince `done: true` olur.
- Süre yetmeyen görev plana konmaz (ör. 5 dakikada sadece kelime tekrarı). Profil yoksa 404.

---

## 9. Haftalık hedef, seri ve rozetler (README 8.3)

> Flutter veri katmanı hazır: `lib/features/progress/data/weekly_progress.dart` → `weeklyProgressProvider` (`weekDots`, `LearningBadge`).

### `GET /progress/weekly`
```json
{
  "today": "2026-12-09", "week_start": "2026-12-07",
  "weekly_goal_days": 5, "active_days_this_week": 3,
  "active_dates_this_week": ["2026-12-07", "2026-12-08", "2026-12-09"],
  "goal_met": false,
  "this_week": { "writings": 2, "vocabulary_reviews": 10, "practice_answers": 6, "reading_answers": 3 },
  "streak": { "current": 3, "longest": 5 },
  "badges": [ { "id": "first_writing", "title": "İlk yazı", "description": "İlk yazını değerlendirt",
                "earned": true, "progress": 1, "threshold": 1 } ]
}
```
- Hafta Pazartesi başlar (Türkiye saati). "Çalışılan gün" = o gün en az bir yazı, kelime tekrarı, alıştırma veya test cevabı.
- Haftalık hedef: "Bu hafta 3 / 5 gün" (7 günlük nokta dizisi: `active_dates_this_week`).
- Seri, gün bitmeden kaybolmaz; kazanılan rozet geri alınmaz (cezalandırıcı olmayan tasarım, README 8.3).
  Seri kopunca kırmızı uyarı yerine nazik bir dil kullanın ("Yeniden başlamak için harika bir gün").
- Rozetler: kazanılmamışlar gri + `progress / threshold` ("3 / 10 yazı").

---

## 10. Sık karşılaşılan sorunlar

| Sorun | Çözüm |
|---|---|
| Android emülatöründe bağlantı hatası | Base URL `10.0.2.2:8001` olmalı; Android'de `http` için `usesCleartextTraffic` izni gerekebilir |
| Türkçe karakterler bozuk | `jsonDecode(utf8.decode(response.bodyBytes))` kullanın |
| Her istekte 401 | `Authorization: Bearer <token>` başlığını ve `Bearer` sonrası boşluğu kontrol edin |
| Writing isteği zaman aşımına uğruyor | İstemci zaman aşımını en az 90 sn yapın |

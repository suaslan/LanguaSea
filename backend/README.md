# LanguaSea Backend (FastAPI)

Flutter uygulamasının konuştuğu sunucu. Kimlik doğrulama Supabase Auth ile, veriler PostgreSQL'de
(Supabase), yazı değerlendirmesi Claude (Anthropic) ile yapılır. Flutter veritabanına ve yapay zekâya
**doğrudan bağlanmaz**: Flutter → FastAPI → PostgreSQL / Claude (README 3.1, 3.4).

Bütün endpoint'lerin örnek istek/cevapları: [../docs/API_REHBERI.md](../docs/API_REHBERI.md).
Gizlilik bilgileri: [../docs/GIZLILIK_POLITIKASI.md](../docs/GIZLILIK_POLITIKASI.md).

## Kurulum

Gereken: Python 3.12, bir Supabase projesi, bir Anthropic API anahtarı.

```powershell
cd backend
python -m venv .venv
.venv\Scripts\Activate.ps1        # prompt'ta (.venv) görünmeli
pip install -r requirements.txt
```

`.env.example` dosyasını `.env` adıyla kopyalayıp doldur. **`.env` GitHub'a yüklenmez** ve hiçbir yere
yapıştırılmaz.

| Ayar | Anlamı |
|---|---|
| `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD` | Supabase PostgreSQL bağlantısı |
| `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` | Giriş (JWT) doğrulaması için açık anahtar adresi |
| `ANTHROPIC_API_KEY` | Yazı değerlendirmesi için Claude anahtarı (sadece sunucuda) |
| `ANTHROPIC_MODEL` | Model adı (varsayılan `claude-haiku-5-5`) |
| `DAILY_WRITING_LIMIT` | Kullanıcı başına günlük yazı sınırı (varsayılan 20, Türkiye saatiyle 00:00'da yenilenir) |
| `DAILY_NEW_WORDS` | Günde en fazla yeni kelime sayısı (varsayılan 5) |
| `CORS_ORIGINS` | Yayında Flutter web adresi (virgülle ayrılmış); mobilde gerekmez |
| `APP_ENV` | `production` ise `/docs`, `/redoc` ve `/openapi.json` kapanır |
| `TEST_USER_EMAIL`, `TEST_USER_PASSWORD` | Sadece `get_token.py` için (geliştirme) |

## Veritabanını kurma

Supabase → SQL Editor'de, **boş bir projede**, her dosyayı **bir kez** çalıştır:

1. `sql/schema.sql`: bütün tablolar (RLS açık).
2. Veriler: `sql/seed_questions.sql` (seviye testi, 54 soru), `sql/seed_writing_tasks.sql` (12 görev),
   `sql/seed_vocabulary.sql` (60 kelime), `sql/seed_practice_questions.sql` (54 alıştırma sorusu).
3. Konu anlatımları (RAG havuzu, 18 konu): `sql/004_grammar_explanations.sql` içindeki **`insert into`**
   bölümü. (Dosyanın başındaki `create table` schema.sql'de zaten var.)

`002`–`007` numaralı dosyalar geliştirme sırasında eklenen **değişiklikleri** (migration) gösterir;
`schema.sql` hepsinin son halini içerir. Yeni projede onları ayrıca çalıştırma.

Bağlantıyı denemek için: `python check_db.py`.

## Çalıştırma

```powershell
fastapi dev app/main.py --reload-dir app --port 8001
```

- `--reload-dir app`: OneDrive `.venv` dosyalarına dokunduğunda sunucu gereksiz yeniden başlamasın.
- Gerçek telefondan bağlanmak için `--host 0.0.0.0` ekle ve Windows güvenlik duvarında 8001 portuna izin ver.
- Tarayıcıda `http://127.0.0.1:8001/docs` açılırsa sunucu hazırdır (yayında kapalıdır).
- Endpoint'leri `/docs`'ta denemek için token: `python get_token.py` (sadece geliştirme).

## Testler

```powershell
python -m pytest
```

Testler gerçek veritabanına ve yapay zekâya **bağlanmaz** (sahte veritabanı ve sahte AI kullanılır), bu
yüzden `.env` olmadan da çalışır. Kural fonksiyonları (puanlama, tekrar aralığı, öğrenen model, günlük
plan, seri/rozet) ayrı ve bağımsız test edilir. `tests/test_security.py` her endpoint'in kimliksiz isteği
reddettiğini kontrol eder.

## Klasör yapısı

| Dosya | Görevi |
|---|---|
| `app/main.py` | Uygulama girişi, CORS, router'lar |
| `app/auth.py` | Supabase JWT (ES256) doğrulama; her özel endpoint buna bağlıdır |
| `app/assessments.py`, `scoring.py` | Seviye testi ve kademeli eşik puanlaması |
| `app/profiles.py` | Profil, yapay zekâ izni, beceri seviyeleri, veri silme |
| `app/writing.py`, `writing_ai.py` | Writing Assistant: günlük limit, Claude çağrısı, çıktı doğrulama, RAG |
| `app/learning.py`, `mastery.py` | Öğrenen model: konu ustalığı (üstel hareketli ortalama), seviye güncelleme |
| `app/vocabulary.py`, `srs.py`, `word_selection.py` | Kelime tekrarı: 1-3-7-14-30 gün aralıkları, hedefe göre yeni kelime |
| `app/grammar_coach.py` | Zayıf konu için anlatım + alıştırma + yazma görevi |
| `app/planning.py`, `daily_plan.py` | Günlük plan (süre paylaşımı) |
| `app/gamification.py`, `weekly.py` | Haftalık hedef, seri, rozetler (cezalandırıcı olmayan) |
| `app/progress.py` | Gelişim paneli |
| `sql/` | Şema, migration'lar ve başlangıç verileri |
| `tests/` | Birim ve endpoint testleri |

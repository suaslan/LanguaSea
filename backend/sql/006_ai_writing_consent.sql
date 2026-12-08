-- 006_ai_writing_consent.sql – Yazıların yapay zekâya gönderilmesi için kalıcı izin
--
-- README 10.3 (gizlilik): kullanıcı, yazısının yapay zekâ servisine gönderilmesine
-- açıkça izin vermeden Writing değerlendirmesi yapılmaz.
--   NULL  = kullanıcı henüz karar vermedi → izin yok sayılır
--   false = kullanıcı izni kapattı
--   true  = kullanıcı izin verdi (profil ekranından istediği zaman geri alabilir)
-- Varsayılan değer bilerek yok: eski ve yeni kullanıcılar kendiliğinden izin vermiş sayılmaz.
--
-- Supabase SQL Editor'de bir kez çalıştırılır.

alter table user_profiles
  add column if not exists allow_ai_writing_evaluation boolean;

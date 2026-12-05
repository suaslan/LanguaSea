-- 002_profile_self_assessment.sql – Profil tablosuna öz değerlendirme sütunu
--
-- README 4.1: Onboarding'de kullanıcıdan "isteğe bağlı öz değerlendirme" bilgisi alınır.
-- Öz değerlendirme test sonucunun yerine geçmez; sadece başlangıç bağlamı sağlar.
-- Boş bırakılabilir (NULL = kullanıcı seviyesini bilmiyor).

alter table user_profiles
  add column self_assessed_level text
    check (self_assessed_level in ('A1', 'A2', 'B1', 'B2', 'C1', 'C2'));

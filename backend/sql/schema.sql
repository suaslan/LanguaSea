-- schema.sql – LanguaSea veritabanı tabloları (seviye testi aşaması)
--
-- Bu dosya ne işe yarar?
-- - Supabase'teki tabloların nasıl oluşturulduğunu belgeler.
-- - Boş bir Supabase projesinde SQL Editor'de bir kez çalıştırılarak
--   aynı veritabanı yapısı kurulabilir.
--
-- Dayanak: README 3.6 (Temel Veri Varlıkları), 4.4–4.6 (soru havuzu), 10.1 (güvenlik)
-- Not: README'deki "Users" tablosu = Supabase Auth'un auth.users tablosu.
-- Her tabloda RLS açıktır; tablolara yalnızca backend (postgres kullanıcısı) erişir.

-- Okuma metinleri (Reading soruları bu metinlere bağlanır)
create table reading_passages (
  id bigint generated always as identity primary key,
  level text not null check (level in ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
  title text not null,
  body text not null,
  created_at timestamptz not null default now()
);

-- Soru havuzu (README 3.6 Questions, 4.4, 4.6)
create table questions (
  id bigint generated always as identity primary key,
  skill text not null check (skill in ('grammar', 'vocabulary', 'reading')),
  level text not null check (level in ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
  topic text not null,
  question_type text not null default 'multiple_choice'
    check (question_type in ('multiple_choice')),
  prompt text not null,
  options text[] not null check (array_length(options, 1) = 4),
  correct_option smallint not null check (correct_option between 0 and 3),
  explanation text,
  learning_outcome text,
  passage_id bigint references reading_passages (id),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  check (skill <> 'reading' or passage_id is not null)
);

-- Kullanıcı profili (README 3.6 UserProfiles, 2.3 öğrenme amaçları, 4.1 onboarding)
create table user_profiles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  learning_goals text[] not null default '{}'
    check (learning_goals <@ array['daily', 'business', 'academic', 'general']),
  daily_minutes smallint check (daily_minutes between 5 and 240),
  preferred_language text not null default 'tr',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  -- README 4.1: isteğe bağlı öz değerlendirme (sql/002_profile_self_assessment.sql ile eklendi)
  self_assessed_level text check (self_assessed_level in ('A1', 'A2', 'B1', 'B2', 'C1', 'C2'))
);

-- Test oturumları (README 3.6 AssessmentSessions)
create table assessment_sessions (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  status text not null default 'in_progress'
    check (status in ('in_progress', 'completed', 'abandoned')),
  started_at timestamptz not null default now(),
  finished_at timestamptz,
  check (status <> 'completed' or finished_at is not null)
);

-- Verilen cevaplar (README 3.6 AssessmentResponses: yanıt, süre, puan)
create table assessment_responses (
  id bigint generated always as identity primary key,
  session_id bigint not null references assessment_sessions (id) on delete cascade,
  question_id bigint not null references questions (id),
  selected_option smallint check (selected_option between 0 and 3),  -- NULL = "Bilmiyorum"
  is_correct boolean not null,
  response_time_ms integer check (response_time_ms >= 0),
  answered_at timestamptz not null default now(),
  unique (session_id, question_id)
);

-- Test sonucu, hiç değişmez (README 3.6 SkillAssessments)
create table skill_assessments (
  id bigint generated always as identity primary key,
  session_id bigint not null references assessment_sessions (id) on delete cascade,
  skill text not null check (skill in ('grammar', 'vocabulary', 'reading', 'listening', 'writing', 'speaking')),
  estimated_level text not null check (estimated_level in ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
  correct_count smallint not null,
  total_count smallint not null,
  created_at timestamptz not null default now(),
  unique (session_id, skill)
);

-- Şu anki seviye, sürekli güncellenir (tasarım ilkesi: dinamik öğrenme)
create table user_skill_levels (
  user_id uuid not null references auth.users (id) on delete cascade,
  skill text not null check (skill in ('grammar', 'vocabulary', 'reading', 'listening', 'writing', 'speaking')),
  current_level text not null check (current_level in ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
  source text not null check (source in ('assessment', 'practice')),
  updated_at timestamptz not null default now(),
  primary key (user_id, skill)
);

-- README 10.1: bütün tablolarda RLS açık
alter table reading_passages enable row level security;
alter table questions enable row level security;
alter table user_profiles enable row level security;
alter table assessment_sessions enable row level security;
alter table assessment_responses enable row level security;
alter table skill_assessments enable row level security;
alter table user_skill_levels enable row level security;

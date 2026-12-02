-- schema.sql – LanguaSea veritabanı tabloları (seviye testi, profil, Writing Assistant)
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

-- ---- Writing Assistant ve öğrenen model (sql/003_writing.sql ile eklendi) ----

-- Yazma görevleri: seviyeye uygun yönergeler (README 6.2 "görev yönergesi")
create table writing_tasks (
  id bigint generated always as identity primary key,
  level text not null check (level in ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
  title text not null,
  instructions text not null,
  min_words smallint not null default 30,
  max_words smallint not null default 400,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  check (min_words > 0 and min_words <= max_words and max_words <= 400)
);

-- Kullanıcının gönderdiği yazılar ve rubrik puanları (README 3.6, 6.2)
-- Puanlar 1–5 arası; task_completion_score serbest yazıda (görev yoksa) boş kalır.
create table writing_submissions (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  task_id bigint references writing_tasks (id),            -- NULL = serbest yazı
  body text not null,
  word_count smallint not null check (word_count between 1 and 400),
  level_at_submission text not null
    check (level_at_submission in ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
  grammar_score smallint not null check (grammar_score between 1 and 5),
  vocabulary_score smallint not null check (vocabulary_score between 1 and 5),
  mechanics_score smallint not null check (mechanics_score between 1 and 5),       -- yazım ve noktalama
  sentence_structure_score smallint not null check (sentence_structure_score between 1 and 5),
  coherence_score smallint not null check (coherence_score between 1 and 5),       -- tutarlılık ve akıcılık
  task_completion_score smallint check (task_completion_score between 1 and 5),
  overall_comment text not null,
  model text not null,                                     -- hangi yapay zekâ modeli kullanıldı
  input_tokens integer check (input_tokens >= 0),          -- maliyet ölçümü için
  output_tokens integer check (output_tokens >= 0),
  created_at timestamptz not null default now()
);

-- Günlük limit sayımı "bu kullanıcının bugünkü yazıları" sorgusunu hızlandırır
create index writing_submissions_user_created_idx
  on writing_submissions (user_id, created_at);

-- Yazıdaki her hata ayrı bir satır (README 6.2 geri bildirim biçimi, 5.1 hata örüntüleri)
create table writing_errors (
  id bigint generated always as identity primary key,
  submission_id bigint not null references writing_submissions (id) on delete cascade,
  criterion text not null check (criterion in (
    'grammar', 'vocabulary', 'mechanics', 'sentence_structure', 'coherence', 'task_completion'
  )),
  topic text,                  -- soru havuzundaki konu etiketi (ör. 'past simple'); eşleşmezse NULL
  original text not null,      -- kullanıcının yazdığı ifade
  correction text not null,    -- önerilen düzeltme
  explanation text not null,   -- kısa açıklama
  alternative text             -- alternatif doğal ifade (isteğe bağlı)
);

-- Öğrenen model: kullanıcı × beceri × konu → ustalık (README 5.5)
-- Test, alıştırma ve yazı aynı tabloyu besler.
create table user_topic_mastery (
  user_id uuid not null references auth.users (id) on delete cascade,
  skill text not null check (skill in ('grammar', 'vocabulary', 'reading', 'listening', 'writing', 'speaking')),
  topic text not null,
  mastery numeric(4, 3) not null check (mastery between 0 and 1),
  observations integer not null default 0 check (observations >= 0),
  updated_at timestamptz not null default now(),
  primary key (user_id, skill, topic)
);

-- README 10.1: bütün tablolarda RLS açık
alter table reading_passages enable row level security;
alter table questions enable row level security;
alter table user_profiles enable row level security;
alter table assessment_sessions enable row level security;
alter table assessment_responses enable row level security;
alter table skill_assessments enable row level security;
alter table user_skill_levels enable row level security;
alter table writing_tasks enable row level security;
alter table writing_submissions enable row level security;
alter table writing_errors enable row level security;
alter table user_topic_mastery enable row level security;

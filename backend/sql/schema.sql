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
  -- 'placement' = seviye testi, 'practice' = Grammar Coach alıştırması (sql/007_grammar_practice.sql)
  purpose text not null default 'placement' check (purpose in ('placement', 'practice')),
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
  self_assessed_level text check (self_assessed_level in ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
  -- README 10.3: yazının yapay zekâya gönderilmesine kalıcı izin (sql/006_ai_writing_consent.sql)
  -- NULL = karar verilmedi (izin yok), false = kapalı, true = izin verildi
  allow_ai_writing_evaluation boolean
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

-- ---- RAG anlatım havuzu (sql/004_grammar_explanations.sql ile eklendi) ----

-- Doğrulanmış dil bilgisi anlatımları; topic = questions.topic (README 6.3)
create table grammar_explanations (
  id bigint generated always as identity primary key,
  topic text not null unique,
  level text not null check (level in ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
  title text not null,               -- Türkçe başlık
  rule text not null,                -- kural (Türkçe)
  examples text[] not null,          -- İngilizce örnek cümleler
  common_mistake text not null,      -- sık yapılan hata ve doğrusu
  source text not null default 'LanguaSea ekibi (taslak, gözden geçirilecek)',
  created_at timestamptz not null default now()
);

-- ---- Kelime tekrarı (sql/005_vocabulary.sql ile eklendi) ----

-- Kelime havuzu (README 6.4: anlam, tür, telaffuz, örnek cümle, bağlam)
create table vocabulary_items (
  id bigint generated always as identity primary key,
  word text not null,
  meaning_tr text not null,                   -- Türkçe anlamı
  part_of_speech text not null check (part_of_speech in (
    'noun', 'verb', 'adjective', 'adverb', 'phrase', 'preposition', 'conjunction'
  )),
  pronunciation text,                         -- IPA, ör. /ˈæp.əl/
  example text not null,                      -- İngilizce örnek cümle
  level text not null check (level in ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
  context text not null default 'general'     -- öğrenme amacıyla eşleşir (README 2.3)
    check (context in ('daily', 'business', 'academic', 'general')),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (word, part_of_speech)
);

-- Kullanıcının her kelimedeki durumu (README 3.6 UserVocabulary, 7.3 kelime durumları)
-- step: tekrar aralığı listesindeki sıra (0 = 1 gün, 1 = 3 gün, 2 = 7 gün, ...)
create table user_vocabulary (
  user_id uuid not null references auth.users (id) on delete cascade,
  item_id bigint not null references vocabulary_items (id) on delete cascade,
  status text not null default 'new'
    check (status in ('new', 'learning', 'strengthened', 'review_needed')),
  step smallint not null default 0 check (step >= 0),
  next_review_at timestamptz not null default now(),
  last_reviewed_at timestamptz,
  correct_count integer not null default 0 check (correct_count >= 0),
  wrong_count integer not null default 0 check (wrong_count >= 0),
  added_by_user boolean not null default false,   -- README 6.4: kişisel listeye eklendi mi
  created_at timestamptz not null default now(),
  primary key (user_id, item_id)
);

-- "Bugün tekrar zamanı gelen kelimeler" sorgusunu hızlandırır
create index user_vocabulary_due_idx on user_vocabulary (user_id, next_review_at);

-- Her tekrarın kaydı (tasarım ilkesi: her cevap saklanır; README 5.1 tekrar başarısı)
create table vocabulary_reviews (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  item_id bigint not null references vocabulary_items (id) on delete cascade,
  result text not null check (result in ('easy', 'hard', 'forgot')),
  step_before smallint not null,
  step_after smallint not null,
  response_time_ms integer check (response_time_ms >= 0),
  reviewed_at timestamptz not null default now()
);

create index vocabulary_reviews_user_idx on vocabulary_reviews (user_id, reviewed_at);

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
alter table grammar_explanations enable row level security;
alter table vocabulary_items enable row level security;
alter table user_vocabulary enable row level security;
alter table vocabulary_reviews enable row level security;

-- Grammar Coach alıştırma cevapları (README 6.3; sql/007_grammar_practice.sql)
create table practice_responses (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  question_id bigint not null references questions (id) on delete cascade,
  selected_option smallint check (selected_option between 0 and 3),  -- NULL = "Bilmiyorum"
  is_correct boolean not null,
  response_time_ms integer check (response_time_ms >= 0),
  created_at timestamptz not null default now()
);

create index practice_responses_user_idx on practice_responses (user_id, created_at);
alter table practice_responses enable row level security;

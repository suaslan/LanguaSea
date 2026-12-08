-- 003_writing.sql – Writing Assistant ve öğrenen model tabloları
--
-- Bu dosya ne işe yarar?
-- - Yazma görevlerini, kullanıcıların yazılarını, yazılardaki hataları ve
--   kullanıcının konu bazlı ustalık puanlarını saklayan tabloları oluşturur.
-- - Supabase SQL Editor'de BİR KEZ çalıştırılır.
--
-- Dayanak: README 3.6 (WritingSubmissions), 5.1 (hata örüntüleri),
--          5.5 (0–1 konu ustalığı), 6.2 (6 ölçütlü rubrik), 10.1 (RLS)

begin;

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
alter table writing_tasks enable row level security;
alter table writing_submissions enable row level security;
alter table writing_errors enable row level security;
alter table user_topic_mastery enable row level security;

commit;

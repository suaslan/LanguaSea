-- Her tabloda RLS açıktır; tablolara yalnızca backend (postgres kullanıcısı) erişir.

create table reading_passages (
  id bigint generated always as identity primary key,
  level text not null check (level in ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
  title text not null,
  body text not null,
  created_at timestamptz not null default now()
);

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
  purpose text not null default 'placement' check (purpose in ('placement', 'practice')),
  check (skill <> 'reading' or passage_id is not null)
);

create table user_profiles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  learning_goals text[] not null default '{}'
    check (learning_goals <@ array['daily', 'business', 'academic', 'general']),
  daily_minutes smallint check (daily_minutes between 5 and 240),
  preferred_language text not null default 'tr',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  self_assessed_level text check (self_assessed_level in ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
  allow_ai_writing_evaluation boolean
);

create table assessment_sessions (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  status text not null default 'in_progress'
    check (status in ('in_progress', 'completed', 'abandoned')),
  started_at timestamptz not null default now(),
  finished_at timestamptz,
  check (status <> 'completed' or finished_at is not null)
);

create table assessment_responses (
  id bigint generated always as identity primary key,
  session_id bigint not null references assessment_sessions (id) on delete cascade,
  question_id bigint not null references questions (id),
  selected_option smallint check (selected_option between 0 and 3),
  is_correct boolean not null,
  response_time_ms integer check (response_time_ms >= 0),
  answered_at timestamptz not null default now(),
  unique (session_id, question_id)
);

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

create table user_skill_levels (
  user_id uuid not null references auth.users (id) on delete cascade,
  skill text not null check (skill in ('grammar', 'vocabulary', 'reading', 'listening', 'writing', 'speaking')),
  current_level text not null check (current_level in ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
  source text not null check (source in ('assessment', 'practice')),
  updated_at timestamptz not null default now(),
  primary key (user_id, skill)
);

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

create table writing_submissions (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  task_id bigint references writing_tasks (id),
  body text not null,
  word_count smallint not null check (word_count between 1 and 400),
  level_at_submission text not null
    check (level_at_submission in ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
  grammar_score smallint not null check (grammar_score between 1 and 5),
  vocabulary_score smallint not null check (vocabulary_score between 1 and 5),
  mechanics_score smallint not null check (mechanics_score between 1 and 5),
  sentence_structure_score smallint not null check (sentence_structure_score between 1 and 5),
  coherence_score smallint not null check (coherence_score between 1 and 5),
  task_completion_score smallint check (task_completion_score between 1 and 5),
  overall_comment text not null,
  model text not null,
  input_tokens integer check (input_tokens >= 0),
  output_tokens integer check (output_tokens >= 0),
  created_at timestamptz not null default now()
);

create index writing_submissions_user_created_idx
  on writing_submissions (user_id, created_at);

create table writing_errors (
  id bigint generated always as identity primary key,
  submission_id bigint not null references writing_submissions (id) on delete cascade,
  criterion text not null check (criterion in (
    'grammar', 'vocabulary', 'mechanics', 'sentence_structure', 'coherence', 'task_completion'
  )),
  topic text,
  original text not null,
  correction text not null,
  explanation text not null,
  alternative text
);

create table user_topic_mastery (
  user_id uuid not null references auth.users (id) on delete cascade,
  skill text not null check (skill in ('grammar', 'vocabulary', 'reading', 'listening', 'writing', 'speaking')),
  topic text not null,
  mastery numeric(4, 3) not null check (mastery between 0 and 1),
  observations integer not null default 0 check (observations >= 0),
  updated_at timestamptz not null default now(),
  primary key (user_id, skill, topic)
);

create table grammar_explanations (
  id bigint generated always as identity primary key,
  topic text not null unique,
  level text not null check (level in ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
  title text not null,
  rule text not null,
  examples text[] not null,
  common_mistake text not null,
  source text not null default 'LanguaSea ekibi (taslak, gözden geçirilecek)',
  created_at timestamptz not null default now()
);

create table vocabulary_items (
  id bigint generated always as identity primary key,
  word text not null,
  meaning_tr text not null,
  part_of_speech text not null check (part_of_speech in (
    'noun', 'verb', 'adjective', 'adverb', 'phrase', 'preposition', 'conjunction'
  )),
  pronunciation text,
  example text not null,
  level text not null check (level in ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
  context text not null default 'general'
    check (context in ('daily', 'business', 'academic', 'general')),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (word, part_of_speech)
);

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
  added_by_user boolean not null default false,
  created_at timestamptz not null default now(),
  primary key (user_id, item_id)
);

create index user_vocabulary_due_idx on user_vocabulary (user_id, next_review_at);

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

create table practice_responses (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  question_id bigint not null references questions (id) on delete cascade,
  selected_option smallint check (selected_option between 0 and 3),
  is_correct boolean not null,
  response_time_ms integer check (response_time_ms >= 0),
  created_at timestamptz not null default now()
);

create index practice_responses_user_idx on practice_responses (user_id, created_at);
alter table practice_responses enable row level security;

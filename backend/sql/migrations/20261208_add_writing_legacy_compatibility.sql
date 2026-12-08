-- Keep the legacy 1-5 writing_submissions table unchanged.
alter table writing_tasks
  add column if not exists is_free_write boolean not null default false;

insert into writing_tasks
  (title, level, instructions, min_words, max_words, is_free_write)
select task.title, task.level, task.instructions, task.min_words,
       task.max_words, true
from (values
  ('Free Writing A1', 'A1', 'Choose any subject and write in your own words.', 8, 60),
  ('Free Writing A2', 'A2', 'Choose any familiar subject and add supporting details.', 20, 100),
  ('Free Writing B1', 'B1', 'Choose a subject, explain your ideas, and support them with examples.', 40, 180),
  ('Free Writing B2', 'B2', 'Choose a subject and develop a clear, supported position.', 60, 260),
  ('Free Writing C1', 'C1', 'Choose a subject and develop a nuanced, coherent response.', 80, 340),
  ('Free Writing C2', 'C2', 'Choose a subject and present a precise, well-structured response.', 100, 400)
) as task(title, level, instructions, min_words, max_words)
where not exists (
  select 1 from writing_tasks existing
  where existing.level = task.level and existing.is_free_write = true
);

create table if not exists writing_submissions_v2 (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  task_id bigint not null references writing_tasks (id) on delete restrict,
  content text not null,
  word_count smallint not null check (word_count between 0 and 400),
  status text not null default 'submitted'
    check (status in ('draft', 'submitted', 'evaluated')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists writing_submissions_v2_user_updated_idx
  on writing_submissions_v2 (user_id, updated_at desc);
create index if not exists writing_submissions_v2_task_idx
  on writing_submissions_v2 (task_id);

create table if not exists writing_feedback (
  id bigint generated always as identity primary key,
  submission_id bigint not null unique
    references writing_submissions_v2 (id) on delete cascade,
  overall_feedback text not null,
  grammar_score smallint not null check (grammar_score between 0 and 100),
  vocabulary_score smallint not null check (vocabulary_score between 0 and 100),
  spelling_punctuation_score smallint not null
    check (spelling_punctuation_score between 0 and 100),
  sentence_structure_score smallint not null
    check (sentence_structure_score between 0 and 100),
  coherence_score smallint not null check (coherence_score between 0 and 100),
  task_completion_score smallint not null
    check (task_completion_score between 0 and 100),
  corrections jsonb not null default '[]'::jsonb
    check (jsonb_typeof(corrections) = 'array'),
  improved_version text not null,
  strengths jsonb not null default '[]'::jsonb
    check (jsonb_typeof(strengths) = 'array'),
  improvement_areas jsonb not null default '[]'::jsonb
    check (jsonb_typeof(improvement_areas) = 'array'),
  created_at timestamptz not null default now()
);

alter table writing_submissions_v2 enable row level security;
alter table writing_feedback enable row level security;

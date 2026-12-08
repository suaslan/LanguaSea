-- Leave existing and new profiles without an implied AI consent value.
alter table user_profiles
  add column if not exists allow_ai_writing_evaluation boolean;

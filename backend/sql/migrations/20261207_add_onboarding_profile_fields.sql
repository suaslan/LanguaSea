-- Add onboarding state without replacing existing profile data.
alter table user_profiles
  add column if not exists self_assessed_level text;

alter table user_profiles
  add column if not exists onboarding_completed boolean not null default false;

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'user_profiles_self_assessed_level_check'
      and conrelid = 'user_profiles'::regclass
  ) then
    alter table user_profiles
      add constraint user_profiles_self_assessed_level_check
      check (self_assessed_level is null or self_assessed_level in ('A1', 'A2', 'B1', 'B2', 'C1', 'C2'));
  end if;
end $$;

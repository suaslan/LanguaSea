alter table user_profiles
  add column self_assessed_level text
    check (self_assessed_level in ('A1', 'A2', 'B1', 'B2', 'C1', 'C2'));

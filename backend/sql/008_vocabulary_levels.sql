-- İlk 60 kelimeden 23'ünün seviyesini açık kaynaklı listelere göre düzeltir.
-- A1-B2: CEFR-J Wordlist 1.5 (Yukio Tono, TUFS); C1-C2: Octanove Vocabulary Profile 1.0 (CC BY-SA 4.0)
-- https://github.com/openlanguageprofiles/olp-en-cefrj
-- Kullanıcıların kelime listeleri ve tekrar geçmişi değişmez. Tekrar çalıştırılması zararsızdır.
update vocabulary_items as i
set level = v.level
from (values
  ('cheap', 'adjective', 'A2'),
  ('borrow', 'verb', 'A1'),
  ('colleague', 'noun', 'B2'),
  ('meeting', 'noun', 'A1'),
  ('healthy', 'adjective', 'A1'),
  ('almost', 'adverb', 'A1'),
  ('opportunity', 'noun', 'A2'),
  ('research', 'noun', 'A2'),
  ('advice', 'noun', 'A2'),
  ('confident', 'adjective', 'A2'),
  ('although', 'conjunction', 'A2'),
  ('remote', 'adjective', 'A2'),
  ('negotiate', 'verb', 'B1'),
  ('significant', 'adjective', 'A2'),
  ('evidence', 'noun', 'A2'),
  ('overcome', 'verb', 'B1'),
  ('reliable', 'adjective', 'B1'),
  ('approach', 'noun', 'B1'),
  ('comprehensive', 'adjective', 'B2'),
  ('hypothesis', 'noun', 'C2'),
  ('meticulous', 'adjective', 'C2'),
  ('scrutiny', 'noun', 'C1'),
  ('eloquent', 'adjective', 'B2')
) as v (word, part_of_speech, level)
where i.word = v.word and i.part_of_speech = v.part_of_speech;

-- seed_writing_tasks.sql – Writing Assistant görev havuzu (12 görev, her seviyeye 2)
--
-- Bu dosya ne işe yarar?
-- - writing_tasks tablosuna seviyelere uygun yazma görevlerini ekler.
-- - Supabase SQL Editor'de BİR KEZ çalıştırılır (iki kez çalışırsa görevler çoğalır).
--
-- Notlar:
-- - Başlıklar Türkçe (uygulamada görünür), yönergeler İngilizce (yazı İngilizce yazılır).
-- - Görevler README 2.3'teki öğrenme amaçlarına (günlük, iş, akademik) ve soru havuzundaki
--   grammar konularına göre seçildi.
-- - Taslaktır; ekipçe gözden geçirilmelidir (README 4.6).

begin;

insert into writing_tasks (level, title, instructions, min_words, max_words) values

('A1', 'Kendini tanıt',
 'Write about yourself. Say your name, your age, where you live and what you like doing. '
 '(İpucu: I am..., I live in..., I like...)',
 30, 60),

('A1', 'Evin ve odan',
 'Describe your home and your room. What is in your room? How many rooms are there in your home? '
 '(İpucu: There is a bed... There are two windows...)',
 30, 60),

('A2', 'Geçen hafta sonun',
 'Write about what you did last weekend. Where did you go? Who were you with? Did you enjoy it? '
 '(İpucu: geçmiş zaman kullan: went, saw, ate...)',
 50, 100),

('A2', 'Arkadaşına davet e-postası',
 'Write an email to a friend and invite them to an event next weekend (a birthday, a picnic or a concert). '
 'Say what you are going to do, when and where. '
 '(İpucu: We are going to...)',
 50, 100),

('B1', 'Unutamadığın bir yolculuk',
 'Write about a journey you will never forget. Describe what was happening when something '
 'surprising or funny happened, and explain why you still remember it.',
 80, 150),

('B1', 'Hocana e-posta: teslim tarihi',
 'Write a polite email to your teacher. Explain why you have not finished your assignment yet '
 'and ask for a few more days. Say what you will do if you get extra time.',
 80, 150),

('B2', 'Uzaktan çalışma: artılar ve eksiler',
 'Some companies now let their employees work from home. Discuss the advantages and disadvantages '
 'of remote work and give your own opinion with reasons and examples.',
 120, 220),

('B2', 'İş başvurusu ön yazısı',
 'Write a cover letter for a job you would like to have. Explain why you are interested in the position, '
 'describe your relevant skills and experience, and say why you would be a good fit for the company.',
 120, 220),

('C1', 'Sosyal medya ve haberler',
 'More and more people get their news from social media. Write an essay evaluating how this affects '
 'the quality of public debate. Consider at least two different perspectives and reach a clear conclusion.',
 180, 280),

('C1', 'Şirketine proje önerisi',
 'Write a formal proposal to your manager for a new project that could improve your company. '
 'Describe the problem, your proposed solution, the expected benefits and the possible risks.',
 180, 280),

('C2', 'Teknoloji insanları yalnızlaştırıyor mu?',
 'Write a discursive essay on the following statement: "Technology connects us to everyone '
 'but brings us closer to no one." Develop a nuanced argument and address counter-arguments.',
 250, 400),

('C2', 'Bir kitap veya film eleştirisi',
 'Write a critical review of a book or film that made a strong impression on you. Analyse its themes, '
 'style and tone, and assess whether it achieves what it sets out to do.',
 250, 400);

commit;

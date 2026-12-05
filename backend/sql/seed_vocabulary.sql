-- seed_vocabulary.sql – Kelime havuzu (60 kelime, her seviyeye 10)
--
-- Bu dosya ne işe yarar?
-- - vocabulary_items tablosuna seviyelere uygun kelimeleri ekler.
-- - 005_vocabulary.sql'den SONRA, Supabase SQL Editor'de BİR KEZ çalıştırılır.
--   (Tekrar çalışırsa "unique" kuralı yüzünden hata verir; kelimeler çoğalmaz.)
--
-- TASLAK: Seviyeler English Vocabulary Profile'a yakın seçildi; ekipçe gözden
-- geçirilecek (README 4.6). Bağlamlar öğrenme amaçlarıyla eşleşir (README 2.3).

insert into vocabulary_items (word, meaning_tr, part_of_speech, pronunciation, example, level, context) values
-- A1
('family', 'aile', 'noun', '/ˈfæm.əl.i/', 'I live with my family in Ankara.', 'A1', 'daily'),
('breakfast', 'kahvaltı', 'noun', '/ˈbrek.fəst/', 'I usually have breakfast at seven o''clock.', 'A1', 'daily'),
('cheap', 'ucuz', 'adjective', '/tʃiːp/', 'This shirt is very cheap.', 'A1', 'daily'),
('weekend', 'hafta sonu', 'noun', '/ˌwiːkˈend/', 'What do you do at the weekend?', 'A1', 'daily'),
('expensive', 'pahalı', 'adjective', '/ɪkˈspen.sɪv/', 'The hotel was too expensive for us.', 'A1', 'daily'),
('busy', 'meşgul, yoğun', 'adjective', '/ˈbɪz.i/', 'I am very busy today.', 'A1', 'general'),
('office', 'ofis', 'noun', '/ˈɒf.ɪs/', 'My office is on the third floor.', 'A1', 'business'),
('learn', 'öğrenmek', 'verb', '/lɜːn/', 'I want to learn English.', 'A1', 'academic'),
('often', 'sık sık', 'adverb', '/ˈɒf.ən/', 'We often go to the cinema.', 'A1', 'general'),
('ticket', 'bilet', 'noun', '/ˈtɪk.ɪt/', 'I bought two tickets for the concert.', 'A1', 'daily'),
-- A2
('borrow', 'ödünç almak', 'verb', '/ˈbɒr.əʊ/', 'Can I borrow your pen, please?', 'A2', 'daily'),
('journey', 'yolculuk', 'noun', '/ˈdʒɜː.ni/', 'The journey to Izmir took six hours.', 'A2', 'daily'),
('colleague', 'iş arkadaşı', 'noun', '/ˈkɒl.iːɡ/', 'My colleague helped me with the report.', 'A2', 'business'),
('improve', 'geliştirmek', 'verb', '/ɪmˈpruːv/', 'I want to improve my speaking skills.', 'A2', 'academic'),
('crowded', 'kalabalık', 'adjective', '/ˈkraʊ.dɪd/', 'The bus was very crowded this morning.', 'A2', 'daily'),
('decide', 'karar vermek', 'verb', '/dɪˈsaɪd/', 'We decided to stay at home.', 'A2', 'general'),
('meeting', 'toplantı', 'noun', '/ˈmiː.tɪŋ/', 'The meeting starts at ten.', 'A2', 'business'),
('healthy', 'sağlıklı', 'adjective', '/ˈhel.θi/', 'Fruit and vegetables are healthy.', 'A2', 'daily'),
('exam', 'sınav', 'noun', '/ɪɡˈzæm/', 'She passed her English exam.', 'A2', 'academic'),
('almost', 'neredeyse', 'adverb', '/ˈɔːl.məʊst/', 'It is almost midnight.', 'A2', 'general'),
-- B1
('afford', '(parası) yetmek, karşılayabilmek', 'verb', '/əˈfɔːd/', 'We can''t afford a new car this year.', 'B1', 'daily'),
('deadline', 'son teslim tarihi', 'noun', '/ˈded.laɪn/', 'The deadline for the project is Friday.', 'B1', 'business'),
('opportunity', 'fırsat', 'noun', '/ˌɒp.əˈtʃuː.nə.ti/', 'This job is a great opportunity for me.', 'B1', 'business'),
('research', 'araştırma', 'noun', '/rɪˈsɜːtʃ/', 'She is doing research on climate change.', 'B1', 'academic'),
('advice', 'tavsiye', 'noun', '/ədˈvaɪs/', 'Can you give me some advice?', 'B1', 'general'),
('apply for', '(bir şeye) başvurmak', 'phrase', '/əˈplaɪ fɔː/', 'I applied for a job at a bank.', 'B1', 'business'),
('confident', 'kendinden emin', 'adjective', '/ˈkɒn.fɪ.dənt/', 'I feel more confident when I speak English now.', 'B1', 'general'),
('reduce', 'azaltmak', 'verb', '/rɪˈdjuːs/', 'We should reduce the amount of plastic we use.', 'B1', 'general'),
('although', '-e rağmen, -dığı halde', 'conjunction', '/ɔːlˈðəʊ/', 'Although it was raining, we went for a walk.', 'B1', 'general'),
('get used to', '-e alışmak', 'phrase', '/ɡet juːst tuː/', 'I am getting used to living in a big city.', 'B1', 'daily'),
-- B2
('remote', 'uzaktan, uzak', 'adjective', '/rɪˈməʊt/', 'Many companies now offer remote work.', 'B2', 'business'),
('negotiate', 'pazarlık etmek, müzakere etmek', 'verb', '/nəˈɡəʊ.ʃi.eɪt/', 'We need to negotiate a better price.', 'B2', 'business'),
('significant', 'önemli, kayda değer', 'adjective', '/sɪɡˈnɪf.ɪ.kənt/', 'There has been a significant increase in prices.', 'B2', 'academic'),
('evidence', 'kanıt', 'noun', '/ˈev.ɪ.dəns/', 'There is no evidence that the drug works.', 'B2', 'academic'),
('in charge of', '-den sorumlu', 'phrase', '/ɪn tʃɑːdʒ əv/', 'She is in charge of the marketing team.', 'B2', 'business'),
('overcome', 'üstesinden gelmek', 'verb', '/ˌəʊ.vəˈkʌm/', 'He overcame his fear of speaking in public.', 'B2', 'general'),
('reliable', 'güvenilir', 'adjective', '/rɪˈlaɪ.ə.bəl/', 'We need a reliable internet connection.', 'B2', 'general'),
('approach', 'yaklaşım', 'noun', '/əˈprəʊtʃ/', 'We need a new approach to this problem.', 'B2', 'academic'),
('whereas', 'oysa, -iken', 'conjunction', '/weəˈræz/', 'I prefer tea, whereas my brother prefers coffee.', 'B2', 'academic'),
('look forward to', 'dört gözle beklemek', 'phrase', '/lʊk ˈfɔː.wəd tuː/', 'I look forward to hearing from you.', 'B2', 'business'),
-- C1
('comprehensive', 'kapsamlı', 'adjective', '/ˌkɒm.prɪˈhen.sɪv/', 'The report gives a comprehensive analysis of the market.', 'C1', 'academic'),
('undermine', 'zayıflatmak, baltalamak', 'verb', '/ˌʌn.dəˈmaɪn/', 'Constant criticism can undermine your confidence.', 'C1', 'general'),
('feasible', 'uygulanabilir, yapılabilir', 'adjective', '/ˈfiː.zə.bəl/', 'Is it feasible to finish the project by May?', 'C1', 'business'),
('stakeholder', 'paydaş', 'noun', '/ˈsteɪkˌhəʊl.dər/', 'All stakeholders were invited to the meeting.', 'C1', 'business'),
('hypothesis', 'hipotez', 'noun', '/haɪˈpɒθ.ə.sɪs/', 'The experiment was designed to test this hypothesis.', 'C1', 'academic'),
('notwithstanding', '-e rağmen', 'preposition', '/ˌnɒt.wɪðˈstæn.dɪŋ/', 'Notwithstanding the bad weather, the event was a success.', 'C1', 'academic'),
('allocate', 'ayırmak, tahsis etmek', 'verb', '/ˈæl.ə.keɪt/', 'The company allocated more money to research.', 'C1', 'business'),
('meticulous', 'titiz, çok dikkatli', 'adjective', '/məˈtɪk.jə.ləs/', 'She is meticulous about checking her work.', 'C1', 'general'),
('arguably', 'tartışmaya açık olsa da, belki de', 'adverb', '/ˈɑːɡ.ju.ə.bli/', 'He is arguably the best player in the team.', 'C1', 'academic'),
('come to terms with', '(bir durumu) kabullenmek', 'phrase', '/kʌm tə tɜːmz wɪð/', 'It took him years to come to terms with the loss.', 'C1', 'general'),
-- C2
('ubiquitous', 'her yerde bulunan', 'adjective', '/juːˈbɪk.wɪ.təs/', 'Smartphones have become ubiquitous in modern life.', 'C2', 'academic'),
('exacerbate', 'kötüleştirmek, şiddetlendirmek', 'verb', '/ɪɡˈzæs.ə.beɪt/', 'The new policy only exacerbated the problem.', 'C2', 'academic'),
('scrutiny', 'yakından inceleme', 'noun', '/ˈskruː.tɪ.ni/', 'The company''s finances are under close scrutiny.', 'C2', 'business'),
('eloquent', 'etkili ve akıcı konuşan', 'adjective', '/ˈel.ə.kwənt/', 'She gave an eloquent speech at the ceremony.', 'C2', 'general'),
('mitigate', 'hafifletmek, azaltmak', 'verb', '/ˈmɪt.ɪ.ɡeɪt/', 'Measures were taken to mitigate the risks.', 'C2', 'business'),
('paradigm', 'paradigma, model', 'noun', '/ˈpær.ə.daɪm/', 'The discovery led to a paradigm shift in physics.', 'C2', 'academic'),
('inadvertently', 'istemeden, farkında olmadan', 'adverb', '/ˌɪn.ədˈvɜː.tənt.li/', 'I inadvertently deleted the file.', 'C2', 'general'),
('discrepancy', 'tutarsızlık, farklılık', 'noun', '/dɪˈskrep.ən.si/', 'There is a discrepancy between the two reports.', 'C2', 'business'),
('nuance', 'ince fark, nüans', 'noun', '/ˈnjuː.ɑːns/', 'Translators must understand the nuances of both languages.', 'C2', 'academic'),
('by the same token', 'aynı şekilde, aynı mantıkla', 'phrase', '/baɪ ðə seɪm ˈtəʊ.kən/', 'He is strict, but by the same token he is fair.', 'C2', 'general');

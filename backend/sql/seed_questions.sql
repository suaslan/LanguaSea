-- seed_questions.sql – Seviye testi soru havuzu (ilk taslak)
--
-- Bu dosya ne işe yarar?
-- - 6 okuma metni ve 54 soru ekler: 3 beceri × 6 seviye (A1–C2) × 3 soru.
-- - Supabase SQL Editor'de BİR KEZ çalıştırılır. İki kez çalıştırılırsa sorular çoğalır.
--
-- README'ye uygunluk:
-- - 4.7: Sorular özgündür; ticari sınavlardan kopyalanmamıştır.
-- - 4.6: Her soruda seviye, konu, açıklama ve hedef kazanım vardır. Seviyeler English
--   Grammar Profile / English Vocabulary Profile'daki tipik seviyelere göre seçilmiştir.
-- - 4.6: Bu bir TASLAKTIR. Sorular ekip tarafından gözden geçirilmeli; sorunlu sorular
--   yeniden yazılmalı veya is_active = false yapılmalıdır.
--
-- correct_option: doğru şıkkın sırası (0 = a, 1 = b, 2 = c, 3 = d)
-- "Bilmiyorum" şıkkı burada yoktur; Flutter her soruya kendisi ekler.

begin;

-- =========================================================================
-- OKUMA METİNLERİ (her seviyeden 1 metin)
-- =========================================================================
insert into reading_passages (level, title, body) values
('A1', 'My Weekend',
 'Hi, I am Deniz. I live in a small house with my parents and my cat, Pamuk. On Saturdays, I get up at nine o''clock and have breakfast with my family. After breakfast, I go to the park with my friend Zeynep. We play tennis there. On Sundays, I stay at home and read books.'),

('A2', 'A Trip to the Market',
 'Last Saturday, Ali went to the market with his grandmother. The market was very busy because it was a sunny day. They wanted to buy vegetables for dinner. His grandmother chose tomatoes, peppers and onions, and Ali carried the heavy bags. On the way home, they stopped at a small café and drank lemonade. Ali was tired but happy.'),

('B1', 'Learning to Cook Online',
 'When Mert started university, he could not cook at all. He usually ate fast food, which was expensive and not very healthy. One day, a friend suggested watching cooking videos online. At first, Mert only made simple dishes like pasta and omelettes. After a few months, he became more confident and started inviting friends for dinner. Now he says that cooking helps him relax after a long day of lectures, and he saves a lot of money.'),

('B2', 'The Rise of Hybrid Work',
 'Since 2020, many companies have allowed employees to work from home. Supporters argue that remote work saves time, since employees no longer need to commute, and gives people more control over their schedules. However, critics point out that working alone can lead to feelings of isolation and that it is harder to build trust within a team when colleagues rarely meet in person. As a result, a growing number of companies are choosing a hybrid model, in which staff spend some days in the office and others at home.'),

('C1', 'The Paradox of Choice',
 'It is widely assumed that having more options makes people happier. Yet a growing body of research suggests that the opposite may be true. When faced with dozens of similar products, consumers often find it harder to make a decision and, once they have chosen, are more likely to regret their choice, wondering whether another option would have been better. Some psychologists argue that this "paradox of choice" explains why shoppers sometimes leave a store empty-handed despite being surrounded by alternatives. Limiting options, they suggest, may paradoxically increase satisfaction.'),

('C2', 'The Reconstructive Nature of Memory',
 'Far from being a faithful recording of past events, human memory is reconstructive. Each time we recall an experience, we do not simply retrieve a stored file; rather, we rebuild it, often incorporating details from later experiences, suggestions from others or our own expectations. This malleability, while occasionally embarrassing, is not necessarily a flaw. Some researchers contend that a flexible memory allows us to update our understanding of the world and to imagine future scenarios by recombining fragments of the past. The implications for eyewitness testimony, however, are sobering.');

-- =========================================================================
-- GRAMMAR (18 soru)
-- =========================================================================
insert into questions (skill, level, topic, prompt, options, correct_option, explanation, learning_outcome) values
('grammar', 'A1', 'verb be',
 'My brother ___ a teacher.',
 array['am', 'are', 'be', 'is'], 3,
 'Tekil üçüncü şahısla (he/she/it, my brother) "be" fiilinin şimdiki zaman hâli "is" olur.',
 '"be" fiilini şahıslara göre doğru kullanır.'),

('grammar', 'A1', 'present simple',
 'She ___ to school every day.',
 array['goes', 'go', 'going', 'gone'], 0,
 'Geniş zamanda (present simple) he/she/it ile fiile -s/-es eklenir: go → goes.',
 'Geniş zamanda üçüncü tekil şahıs ekini kullanır.'),

('grammar', 'A1', 'there is / there are',
 'There ___ two cats in the garden.',
 array['is', 'be', 'are', 'am'], 2,
 'Çoğul isimlerle (two cats) "there are" kullanılır.',
 '"There is / there are" yapısını tekil ve çoğul isimlerle doğru kullanır.'),

('grammar', 'A2', 'past simple',
 'We ___ a great film last night.',
 array['see', 'saw', 'seen', 'seeing'], 1,
 '"Last night" geçmişte bitmiş bir zamanı gösterir; düzensiz fiil "see" geçmiş zamanda "saw" olur.',
 'Düzensiz fiillerin geçmiş zaman hâlini kullanır.'),

('grammar', 'A2', 'comparatives',
 'This box is ___ than that one.',
 array['heavy', 'heaviest', 'more heavy', 'heavier'], 3,
 '"Than" karşılaştırma yapıldığını gösterir. -y ile biten kısa sıfatlarda y → ier olur: heavy → heavier.',
 'Kısa sıfatların karşılaştırma hâlini kullanır.'),

('grammar', 'A2', 'be going to',
 'Look at those dark clouds! It ___ rain.',
 array['is going to', 'will to', 'going', 'goes to'], 0,
 'Şu an görülen bir işarete (kara bulutlar) dayanan tahminlerde "be going to" kullanılır.',
 'Kanıta dayalı gelecek tahminlerinde "be going to" kullanır.'),

('grammar', 'B1', 'present perfect',
 'I ___ in this city since 2019.',
 array['live', 'am living', 'have lived', 'lived'], 2,
 '"Since" geçmişte başlayıp hâlâ devam eden bir durumu gösterir; bu yüzden present perfect kullanılır.',
 'Present perfect yapısını "since/for" ile kullanır.'),

('grammar', 'B1', 'first conditional',
 'If it rains tomorrow, we ___ at home.',
 array['stayed', 'would stay', 'stay will', 'will stay'], 3,
 'Gelecekteki gerçek bir olasılık için birinci tip koşul kullanılır: If + geniş zaman, will + fiil.',
 'Birinci tip koşul cümlesi kurar.'),

('grammar', 'B1', 'past continuous',
 'I was having dinner when the phone ___.',
 array['rang', 'was ringing', 'rings', 'has rung'], 0,
 'Devam eden bir eylemi (was having) kesen kısa eylem past simple ile anlatılır: rang.',
 'Past continuous ile past simple arasındaki ilişkiyi kurar.'),

('grammar', 'B2', 'third conditional',
 'If I ___ about the problem, I would have helped you.',
 array['knew', 'have known', 'had known', 'would know'], 2,
 'Geçmişte gerçekleşmemiş bir durum için üçüncü tip koşul kullanılır: If + past perfect, would have + V3.',
 'Üçüncü tip koşul cümlesi kurar.'),

('grammar', 'B2', 'passive with modals',
 'The report must ___ by Friday.',
 array['finish', 'be finished', 'have finish', 'finishing'], 1,
 'Raporu biri bitirecek; rapor eylemi yapan değil, etkilenen. Modal fiillerden sonra edilgen yapı: must + be + V3.',
 'Modal fiillerle edilgen (passive) yapı kurar.'),

('grammar', 'B2', 'reported speech',
 'She told me that she ___ the email the day before.',
 array['sends', 'has sent', 'will send', 'had sent'], 3,
 'Dolaylı anlatımda (reported speech) geçmişten daha önceki bir eylem past perfect ile aktarılır.',
 'Dolaylı anlatımda zaman kaydırması yapar.'),

('grammar', 'C1', 'inversion',
 'Not only ___ late, but he also forgot the tickets.',
 array['he was', 'was he', 'he is', 'did he be'], 1,
 '"Not only" cümle başına gelince özne ile yardımcı fiil yer değiştirir (inversion): was he.',
 'Olumsuz zarflardan sonra devrik yapı kullanır.'),

('grammar', 'C1', 'mixed conditional',
 'If she had taken the job, she ___ in Paris now.',
 array['would live', 'would have lived', 'will live', 'lives'], 0,
 'Geçmişteki bir koşulun (had taken) şimdiki sonucu (now) için karma koşul kullanılır: would + fiil.',
 'Karma (mixed) koşul cümlesi kurar.'),

('grammar', 'C1', 'would rather',
 'I''d rather you ___ anyone about this yet.',
 array['don''t tell', 'didn''t tell', 'not telling', 'won''t tell'], 1,
 '"Would rather + başka bir özne" yapısında şimdiki ya da gelecek zaman için past simple kullanılır.',
 '"Would rather" yapısını farklı öznelerle kullanır.'),

('grammar', 'C2', 'subjunctive',
 'The committee insisted that the proposal ___ reviewed again.',
 array['is', 'was', 'be', 'being'], 2,
 '"Insist, demand, recommend that" gibi yapılardan sonra resmî dilde dilek kipi (subjunctive) kullanılır: fiilin yalın hâli (be).',
 'Resmî dilde dilek kipini (subjunctive) kullanır.'),

('grammar', 'C2', 'inversion with little',
 'Little ___ that the decision would change her life.',
 array['she knew', 'did she know', 'she did know', 'knew she'], 1,
 '"Little" olumsuz anlamla cümle başına gelince devrik yapı gerekir: did + özne + fiil.',
 'Vurgu için ileri düzey devrik yapılar kullanır.'),

('grammar', 'C2', 'inverted conditional',
 '___ it not been for your help, I would never have finished on time.',
 array['Had', 'Were', 'Has', 'Would'], 0,
 'Üçüncü tip koşulda "if" düşürülüp devrik yapı kurulabilir: Had it not been for = If it had not been for.',
 '"If" kullanmadan devrik koşul cümlesi kurar.');

-- =========================================================================
-- VOCABULARY (18 soru)
-- =========================================================================
insert into questions (skill, level, topic, prompt, options, correct_option, explanation, learning_outcome) values
('vocabulary', 'A1', 'opposites',
 'What is the opposite of "hot"?',
 array['cold', 'warm', 'big', 'dry'], 0,
 '"Hot" (sıcak) kelimesinin zıt anlamlısı "cold" (soğuk) olur.',
 'Temel sıfatların zıt anlamlılarını bilir.'),

('vocabulary', 'A1', 'everyday objects',
 'I write with a ___.',
 array['plate', 'chair', 'shoe', 'pen'], 3,
 'Yazı yazmak için "pen" (kalem) kullanılır.',
 'Günlük nesnelerin adlarını bilir.'),

('vocabulary', 'A1', 'days of the week',
 'Monday, Tuesday, ___, Thursday',
 array['Friday', 'Sunday', 'Wednesday', 'Saturday'], 2,
 'Haftanın günleri sırasıyla: Monday, Tuesday, Wednesday, Thursday...',
 'Haftanın günlerini sırasıyla bilir.'),

('vocabulary', 'A2', 'adjectives of size',
 '"Huge" means ___.',
 array['very small', 'very old', 'very big', 'very fast'], 2,
 '"Huge" çok büyük, devasa anlamına gelir.',
 'Boyut bildiren yaygın sıfatları bilir.'),

('vocabulary', 'A2', 'restaurants',
 'I need to ___ a table at the restaurant for Saturday.',
 array['book', 'write', 'take', 'pay'], 0,
 'Restoranda önceden yer ayırtmak için "book a table" kalıbı kullanılır.',
 'Günlük hizmetlerle ilgili kalıpları kullanır.'),

('vocabulary', 'A2', 'feelings',
 'She was very ___ when she heard the bad news.',
 array['boring', 'excited', 'sad', 'hungry'], 2,
 'Kötü bir haber duyan kişi üzgün (sad) olur.',
 'Duygu bildiren temel sıfatları bilir.'),

('vocabulary', 'B1', 'collocations: do / make',
 'Can you ___ me a favour?',
 array['make', 'give', 'take', 'do'], 3,
 '"Do someone a favour" (birine iyilik yapmak) sabit bir kalıptır; "make" kullanılmaz.',
 '"Do" ve "make" ile kurulan sık kalıpları ayırt eder.'),

('vocabulary', 'B1', 'travel',
 'The flight was ___ because of the storm.',
 array['cancelled', 'refused', 'removed', 'finished'], 0,
 'Gerçekleşmeyen uçuşlar için "cancelled" (iptal edildi) kullanılır.',
 'Seyahatle ilgili kelimeleri bilir.'),

('vocabulary', 'B1', 'phrasal verbs',
 'Please ___ the form and give it to the receptionist.',
 array['fill in', 'put on', 'give up', 'look after'], 0,
 '"Fill in a form" bir formu doldurmak demektir.',
 'Sık kullanılan deyimsel fiilleri (phrasal verbs) bilir.'),

('vocabulary', 'B2', 'business',
 'The company decided to ___ its prices after losing many customers.',
 array['raise', 'reduce', 'rise', 'reject'], 1,
 'Müşteri kaybeden bir şirket mantıken fiyatlarını düşürür (reduce). "Rise" nesne almaz; "raise" ise artırmak demektir.',
 'Bağlamdan uygun fiili seçer; raise/rise farkını bilir.'),

('vocabulary', 'B2', 'describing explanations',
 'His explanation was so ___ that nobody understood what he meant.',
 array['vague', 'precise', 'obvious', 'brief'], 0,
 '"Vague" belirsiz, muğlak demektir; kimsenin anlamaması bunu gösterir.',
 'Soyut kavramları niteleyen sıfatları bilir.'),

('vocabulary', 'B2', 'abilities',
 'She has a ___ for languages; she speaks five of them fluently.',
 array['habit', 'chance', 'talent', 'purpose'], 2,
 '"Have a talent for something" bir şeye yeteneği olmak demektir.',
 'Yetenek ve beceri bildiren kalıpları kullanır.'),

('vocabulary', 'C1', 'collocations',
 'The new evidence ___ doubt on his version of events.',
 array['put', 'cast', 'threw', 'made'], 1,
 '"Cast doubt on something" bir şeyi şüpheli hâle getirmek anlamında sabit bir kalıptır.',
 'İleri düzey eşdizimleri (collocations) kullanır.'),

('vocabulary', 'C1', 'politics and media',
 'The minister''s speech was deliberately ___, avoiding any clear commitment.',
 array['transparent', 'concise', 'ambiguous', 'enthusiastic'], 2,
 '"Ambiguous" birden fazla anlama gelebilen, net olmayan demektir; açık bir söz vermekten kaçınmak bunu gösterir.',
 'Tutum ve üslup bildiren ileri düzey sıfatları bilir.'),

('vocabulary', 'C1', 'phrasal verbs: decisions',
 'We need to ___ the pros and cons before making a final decision.',
 array['carry out', 'weigh up', 'turn down', 'put off'], 1,
 '"Weigh up" artıları ve eksileri tartmak, dikkatle değerlendirmek demektir.',
 'Karar verme ile ilgili deyimsel fiilleri kullanır.'),

('vocabulary', 'C2', 'argumentation',
 'Her argument was so ___ that even her fiercest critics were persuaded.',
 array['cogent', 'tentative', 'spurious', 'verbose'], 0,
 '"Cogent" güçlü ve ikna edici demektir. "Spurious" ise sahte, geçersiz anlamına gelir.',
 'Akademik tartışmada kullanılan nadir sıfatları bilir.'),

('vocabulary', 'C2', 'personality',
 'He has a ___ manner that makes strangers feel uneasy.',
 array['genial', 'affable', 'brusque', 'cordial'], 2,
 '"Brusque" sert, kaba ve kısa konuşan demektir. Diğer üç seçenek sıcak ve dostça anlamına gelir.',
 'Kişiliği ince ayrımlarla betimleyen kelimeleri bilir.'),

('vocabulary', 'C2', 'reputation',
 'The scandal ___ the minister''s reputation beyond repair.',
 array['polished', 'tarnished', 'enhanced', 'restored'], 1,
 '"Tarnish someone''s reputation" birinin itibarını zedelemek demektir.',
 'Mecazi anlamda kullanılan ileri düzey fiilleri bilir.');

-- =========================================================================
-- READING (18 soru, her metne 3 soru)
-- =========================================================================
insert into questions (skill, level, topic, prompt, options, correct_option, explanation, learning_outcome, passage_id) values
('reading', 'A1', 'detail',
 'Who does Deniz live with?',
 array['Her friends', 'Her parents and her cat', 'Her brother', 'Her grandmother'], 1,
 'Metinde "I live in a small house with my parents and my cat" yazıyor.',
 'Kısa bir metinde açıkça verilen bilgiyi bulur.',
 (select id from reading_passages where level = 'A1')),

('reading', 'A1', 'detail',
 'What does Deniz do in the park?',
 array['She plays tennis.', 'She reads books.', 'She has breakfast.', 'She swims.'], 0,
 'Metinde "We play tennis there" yazıyor.',
 'Kısa bir metinde açıkça verilen bilgiyi bulur.',
 (select id from reading_passages where level = 'A1')),

('reading', 'A1', 'detail',
 'What does Deniz do on Sundays?',
 array['She goes to the park.', 'She gets up at nine.', 'She plays tennis.', 'She stays at home and reads.'], 3,
 'Metinde "On Sundays, I stay at home and read books" yazıyor.',
 'Kısa bir metinde açıkça verilen bilgiyi bulur.',
 (select id from reading_passages where level = 'A1')),

('reading', 'A2', 'detail',
 'Why was the market busy?',
 array['It was a holiday.', 'The prices were low.', 'It was early in the morning.', 'It was a sunny day.'], 3,
 'Metinde "The market was very busy because it was a sunny day" yazıyor.',
 'Basit bir anlatıda neden-sonuç bilgisini bulur.',
 (select id from reading_passages where level = 'A2')),

('reading', 'A2', 'detail',
 'What did Ali do at the market?',
 array['He chose the vegetables.', 'He paid for the food.', 'He carried the bags.', 'He sold lemonade.'], 2,
 'Sebzeleri büyükannesi seçti; Ali ise ağır çantaları taşıdı ("Ali carried the heavy bags").',
 'Kişilerin yaptığı eylemleri birbirinden ayırt eder.',
 (select id from reading_passages where level = 'A2')),

('reading', 'A2', 'feelings',
 'How did Ali feel at the end of the day?',
 array['Tired but happy', 'Angry', 'Bored', 'Hungry and sad'], 0,
 'Metnin son cümlesi: "Ali was tired but happy."',
 'Metindeki kişilerin duygularını belirler.',
 (select id from reading_passages where level = 'A2')),

('reading', 'B1', 'reasons',
 'Why did Mert want to change his eating habits?',
 array['Fast food was expensive and unhealthy.', 'His friends complained about his cooking.', 'His doctor told him to.', 'He moved back to his family home.'], 0,
 'Metinde fast food için "expensive and not very healthy" deniyor.',
 'Bir değişikliğin nedenini metinden çıkarır.',
 (select id from reading_passages where level = 'B1')),

('reading', 'B1', 'detail',
 'What did Mert cook at first?',
 array['Complicated dinners', 'Simple dishes like pasta', 'Cakes and desserts', 'Traditional soups'], 1,
 'Metinde "At first, Mert only made simple dishes like pasta and omelettes" yazıyor.',
 'Olayların sırasını ve ayrıntılarını takip eder.',
 (select id from reading_passages where level = 'B1')),

('reading', 'B1', 'main points',
 'According to the text, what is one benefit of cooking for Mert now?',
 array['He has become famous.', 'He no longer goes to lectures.', 'It helps him relax.', 'He sells food to his friends.'], 2,
 'Metinde "cooking helps him relax after a long day of lectures" yazıyor.',
 'Metindeki ana fikirleri ve sonuçları belirler.',
 (select id from reading_passages where level = 'B1')),

('reading', 'B2', 'main idea',
 'What is the main idea of the text?',
 array['Remote work is always better than office work.', 'Remote work has both advantages and disadvantages, so hybrid models are becoming popular.', 'Most companies have stopped allowing remote work.', 'Commuting to the office is enjoyable for most employees.'], 1,
 'Metin önce destekçilerin, sonra eleştirmenlerin görüşlerini veriyor ve hibrit modelin yaygınlaştığı sonucuna varıyor.',
 'Farklı görüşleri içeren bir metnin ana fikrini belirler.',
 (select id from reading_passages where level = 'B2')),

('reading', 'B2', 'opinions',
 'According to critics, what is one problem with remote work?',
 array['It costs companies more money.', 'Working hours become too fixed.', 'Employees have to commute more.', 'People may feel isolated.'], 3,
 'Eleştirmenler "working alone can lead to feelings of isolation" diyor.',
 'Metinde kimin hangi görüşü savunduğunu ayırt eder.',
 (select id from reading_passages where level = 'B2')),

('reading', 'B2', 'vocabulary in context',
 'In the text, a "hybrid model" means ___.',
 array['working only from home', 'working only in the office', 'combining office days and home days', 'working fewer hours per week'], 2,
 'Metin hibrit modeli şöyle tanımlıyor: "staff spend some days in the office and others at home".',
 'Bir kavramın anlamını metindeki tanımdan çıkarır.',
 (select id from reading_passages where level = 'B2')),

('reading', 'C1', 'main idea',
 'What does the research mentioned in the text suggest?',
 array['People always prefer more expensive products.', 'Shoppers never regret their decisions.', 'Having more options can reduce satisfaction.', 'More options always make people happier.'], 2,
 'Metin, yaygın inancın tersine seçenek fazlalığının memnuniyeti azaltabileceğini söylüyor.',
 'Yaygın bir varsayıma karşı çıkan argümanı anlar.',
 (select id from reading_passages where level = 'C1')),

('reading', 'C1', 'inference',
 'Why might shoppers leave a store without buying anything?',
 array['Because prices are too high.', 'Because too many options make deciding difficult.', 'Because the store is closing.', 'Because the products are of poor quality.'], 1,
 'Metne göre benzer ürünlerin çokluğu karar vermeyi zorlaştırıyor ve alışverişçiler eli boş çıkabiliyor.',
 'Metindeki nedensellik ilişkisinden çıkarım yapar.',
 (select id from reading_passages where level = 'C1')),

('reading', 'C1', 'vocabulary in context',
 'The word "paradoxically" in the last sentence suggests that the result is ___.',
 array['exactly what most people expect', 'dangerous for consumers', 'only temporary', 'the opposite of what one might expect'], 3,
 '"Paradoxically", beklenenin tersine anlamına gelir: daha az seçenek daha fazla memnuniyet sağlayabilir.',
 'Soyut bir kelimenin anlamını bağlamdan çıkarır.',
 (select id from reading_passages where level = 'C1')),

('reading', 'C2', 'author''s view',
 'How does the author describe human memory?',
 array['As a perfectly accurate record', 'As a process of rebuilding rather than an exact record', 'As something that can never change', 'As identical to a computer file'], 1,
 'Yazar belleğin "reconstructive" olduğunu, her hatırlamada yeniden inşa edildiğini söylüyor.',
 'Yazarın temel görüşünü ve tezini belirler.',
 (select id from reading_passages where level = 'C2')),

('reading', 'C2', 'argument',
 'According to some researchers, why might a flexible memory be useful?',
 array['It lets us imagine the future by recombining the past.', 'It helps us forget unpleasant events.', 'It makes eyewitness testimony more reliable.', 'It allows us to store more memories.'], 0,
 'Araştırmacılara göre esnek bellek, geçmişin parçalarını birleştirerek gelecek senaryoları hayal etmemizi sağlıyor.',
 'Karmaşık bir argümanın gerekçesini anlar.',
 (select id from reading_passages where level = 'C2')),

('reading', 'C2', 'tone and implication',
 'The word "sobering" in the last sentence suggests that the implications are ___.',
 array['amusing', 'irrelevant', 'serious and worrying', 'encouraging'], 2,
 '"Sobering" insanı ciddiyete ve düşünmeye sevk eden, endişe verici demektir. Belleğin değişebilmesi tanık ifadelerinin güvenilirliğini sorgulatır.',
 'Yazarın tonunu ve ima ettiği anlamı çıkarır.',
 (select id from reading_passages where level = 'C2'));

commit;

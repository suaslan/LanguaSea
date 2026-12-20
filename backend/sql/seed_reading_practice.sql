-- TASLAK: içerik ekip tarafından gözden geçirilmelidir (README 4.6).
-- Reading alıştırmaları: her seviyeye 2 özgün metin, metin başına 3 soru. YALNIZCA BİR KEZ çalıştırılır.
begin;

with passage as (
  insert into reading_passages (level, title, body) values
  ('A1', 'My New Classroom',
   'Hello! My name is Elif. I am a student in Izmir. My classroom is big and bright. There are twenty desks and one whiteboard. My desk is near the window. My teacher is Mr Brown. He is from England and he is very funny. We have English on Mondays and Wednesdays. I like English because we sing songs in class.')
  returning id, level
)
insert into questions (skill, level, topic, purpose, prompt, options, correct_option, explanation, learning_outcome, passage_id)
select 'reading', passage.level, v.topic, 'practice', v.prompt, v.options, v.correct_option, v.explanation, v.learning_outcome, passage.id
from passage, (values
  ('detail', 'Where is Elif''s desk?',
   array['Near the door', 'Near the window', 'Near the whiteboard', 'Near the teacher'], 1,
   'Metinde "My desk is near the window" yazıyor; yani sırası pencerenin yanında.', 'Metindeki ayrıntıları bulur.'),
  ('detail', 'When does Elif have English?',
   array['On Mondays and Wednesdays', 'On Tuesdays', 'Every day', 'On Fridays'], 0,
   '"We have English on Mondays and Wednesdays" cümlesi günleri veriyor.', 'Metindeki ayrıntıları bulur.'),
  ('reasons', 'Why does Elif like English?',
   array['The lessons are short', 'The classroom is big', 'Her friends help her', 'They sing songs in class'], 3,
   '"because" sebep bildirir: "because we sing songs in class".', 'Metindeki sebep-sonuç ilişkisini anlar.')
) as v (topic, prompt, options, correct_option, explanation, learning_outcome)
;

with passage as (
  insert into reading_passages (level, title, body) values
  ('A1', 'At the Café',
   'Can works in a small café near the sea. He starts work at eight o''clock in the morning. He makes coffee and tea, and he sells cakes. The chocolate cake is very popular. Many people come to the café at lunchtime, so Can is busy then. He finishes work at four o''clock. After work, he walks on the beach with his dog.')
  returning id, level
)
insert into questions (skill, level, topic, purpose, prompt, options, correct_option, explanation, learning_outcome, passage_id)
select 'reading', passage.level, v.topic, 'practice', v.prompt, v.options, v.correct_option, v.explanation, v.learning_outcome, passage.id
from passage, (values
  ('detail', 'What time does Can finish work?',
   array['At eight o''clock', 'At lunchtime', 'At four o''clock', 'At five o''clock'], 2,
   '"He finishes work at four o''clock" cümlesi cevabı veriyor; sekiz, işe başlama saati.', 'Metindeki ayrıntıları bulur.'),
  ('detail', 'When is Can busy?',
   array['At lunchtime', 'In the evening', 'Early in the morning', 'At the weekend'], 0,
   'Öğle vakti çok kişi geldiği için o zaman meşgul: "Many people come ... at lunchtime, so Can is busy then".', 'Metindeki ayrıntıları bulur.'),
  ('detail', 'What does Can do after work?',
   array['He makes a cake', 'He goes shopping', 'He swims in the sea', 'He walks with his dog'], 3,
   '"After work, he walks on the beach with his dog" cümlesine bak.', 'Metindeki ayrıntıları bulur.')
) as v (topic, prompt, options, correct_option, explanation, learning_outcome)
;

with passage as (
  insert into reading_passages (level, title, body) values
  ('A2', 'A New Neighbour',
   'Last month, a new family moved into the flat next to ours. At first, we only said hello on the stairs. Then, one evening, there was a knock at the door. It was our neighbour, Maria. She was making soup, but she didn''t have any salt. My mother gave her some and invited her family for tea. They told us about their life in Spain, and we laughed a lot. Now we have dinner together every Friday.')
  returning id, level
)
insert into questions (skill, level, topic, purpose, prompt, options, correct_option, explanation, learning_outcome, passage_id)
select 'reading', passage.level, v.topic, 'practice', v.prompt, v.options, v.correct_option, v.explanation, v.learning_outcome, passage.id
from passage, (values
  ('detail', 'Why did Maria knock at the door?',
   array['She was lost', 'She needed some salt', 'She wanted to complain about noise', 'She brought some soup'], 1,
   'Çorba yapıyordu ama tuzu yoktu: "she didn''t have any salt".', 'Metindeki ayrıntıları bulur.'),
  ('detail', 'Where did Maria''s family live before?',
   array['In Italy', 'In England', 'In Spain', 'In Portugal'], 2,
   '"They told us about their life in Spain" cümlesi önceki ülkelerini gösteriyor.', 'Metindeki ayrıntıları bulur.'),
  ('main idea', 'What is the text mainly about?',
   array['How two families became friends', 'How to make soup', 'A holiday in Spain', 'A problem with a flat'], 0,
   'Metin, merdivende selamlaşmayla başlayıp her cuma yemek yemeye varan bir dostluğu anlatıyor.', 'Metnin ana fikrini belirler.')
) as v (topic, prompt, options, correct_option, explanation, learning_outcome)
;

with passage as (
  insert into reading_passages (level, title, body) values
  ('A2', 'Lost on the First Day',
   'Burak started his first job in Ankara last week. On Monday morning, he left home early because he didn''t want to be late. Unfortunately, he took the wrong bus and got off in a part of the city he didn''t know. His phone battery was dead, so he couldn''t look at a map. He asked an old man for help. The man was going the same way, so they walked together. Burak arrived ten minutes late, but his manager only smiled and said, "Everyone gets lost on the first day."')
  returning id, level
)
insert into questions (skill, level, topic, purpose, prompt, options, correct_option, explanation, learning_outcome, passage_id)
select 'reading', passage.level, v.topic, 'practice', v.prompt, v.options, v.correct_option, v.explanation, v.learning_outcome, passage.id
from passage, (values
  ('reasons', 'Why couldn''t Burak look at a map?',
   array['He left his phone at home', 'There was no internet', 'His phone battery was dead', 'He lost his phone'], 2,
   '"His phone battery was dead, so he couldn''t look at a map": telefonunun şarjı bitmişti.', 'Metindeki sebep-sonuç ilişkisini anlar.'),
  ('detail', 'How did Burak find the office?',
   array['An old man walked with him', 'He took a taxi', 'He called his manager', 'He took another bus'], 0,
   'Yaşlı adam aynı yöne gidiyordu ve birlikte yürüdüler.', 'Metindeki ayrıntıları bulur.'),
  ('feelings', 'How did the manager react?',
   array['The manager was angry', 'The manager was kind', 'The manager was worried', 'The manager was surprised'], 1,
   'Yönetici gülümsedi ve herkesin ilk gün kaybolduğunu söyledi; bu anlayışlı bir tavır.', 'Metindeki kişilerin duygu ve tutumlarını anlar.')
) as v (topic, prompt, options, correct_option, explanation, learning_outcome)
;

with passage as (
  insert into reading_passages (level, title, body) values
  ('B1', 'A Year Without New Clothes',
   'Two years ago, Selin realised that she had clothes in her wardrobe which she had never worn. She decided to try an experiment: she would not buy any new clothes for a whole year. The first two months were difficult, especially when her favourite shops had sales. However, she soon started to enjoy finding new ways to combine the clothes she already had. She also learned how to repair them by watching videos. By the end of the year, she had saved enough money for a trip to Vienna. Selin still buys clothes now, but she always waits a week before she pays for anything.')
  returning id, level
)
insert into questions (skill, level, topic, purpose, prompt, options, correct_option, explanation, learning_outcome, passage_id)
select 'reading', passage.level, v.topic, 'practice', v.prompt, v.options, v.correct_option, v.explanation, v.learning_outcome, passage.id
from passage, (values
  ('reasons', 'What made Selin start the experiment?',
   array['She wanted to visit Vienna', 'She had lost her job', 'Her friends were doing the same', 'She owned clothes she had never worn'], 3,
   'Deneye, dolabında hiç giymediği kıyafetler olduğunu fark edince başladı. Viyana gezisi sebep değil, sonuçtur.', 'Metindeki sebep-sonuç ilişkisini anlar.'),
  ('detail', 'What was hard for Selin at the beginning?',
   array['Repairing old clothes', 'Seeing sales in her favourite shops', 'Finding time to go shopping', 'Explaining her decision'], 1,
   'İlk iki ay, özellikle sevdiği mağazalarda indirim olduğunda zordu.', 'Metindeki ayrıntıları bulur.'),
  ('inference', 'What does the last sentence show about Selin?',
   array['She thinks more carefully before buying', 'She has stopped buying clothes', 'She regrets the experiment', 'She only buys cheap things'], 0,
   'Ödemeden önce bir hafta beklemesi, artık daha düşünerek alışveriş yaptığını gösterir.', 'Metinden çıkarım yapar.')
) as v (topic, prompt, options, correct_option, explanation, learning_outcome)
;

with passage as (
  insert into reading_passages (level, title, body) values
  ('B1', 'The Library of Things',
   'In some cities, you can now borrow much more than books from a library. At a "library of things", members pay a small fee each year and can borrow tools, tents, musical instruments and even sewing machines. The idea is simple: most people use a drill only a few times in their life, so why should everyone own one? These libraries help people save money and reduce waste. They also bring neighbours together, because many of them offer free workshops where volunteers teach practical skills. The main challenge is finding enough space to store everything.')
  returning id, level
)
insert into questions (skill, level, topic, purpose, prompt, options, correct_option, explanation, learning_outcome, passage_id)
select 'reading', passage.level, v.topic, 'practice', v.prompt, v.options, v.correct_option, v.explanation, v.learning_outcome, passage.id
from passage, (values
  ('main idea', 'What is the main idea of the text?',
   array['Libraries should stop lending books', 'Tools are too expensive to repair', 'People can share things instead of owning them', 'Volunteers should be paid'], 2,
   'Metnin ana fikri, az kullanılan eşyaları satın almak yerine ortak kullanmak.', 'Metnin ana fikrini belirler.'),
  ('detail', 'What happens at the free workshops?',
   array['Volunteers teach practical skills', 'Members sell old tools', 'People repair the library', 'Children learn to read'], 0,
   '"free workshops where volunteers teach practical skills" ifadesi cevabı veriyor.', 'Metindeki ayrıntıları bulur.'),
  ('detail', 'What is the biggest difficulty for these libraries?',
   array['Finding members', 'Having enough room for the items', 'Teaching people to use the tools', 'Collecting the yearly fee'], 1,
   '"The main challenge is finding enough space to store everything": asıl sorun depolama yeri.', 'Metindeki ayrıntıları bulur.')
) as v (topic, prompt, options, correct_option, explanation, learning_outcome)
;

with passage as (
  insert into reading_passages (level, title, body) values
  ('B2', 'Can We Trust Online Reviews?',
   'Before choosing a restaurant, a hotel or even a doctor, most of us check what strangers have written online. Reviews feel trustworthy precisely because they appear to come from ordinary people with nothing to gain. Yet this trust is not always justified. Some businesses pay for positive comments, while others ask friends and employees to post them. Even genuine reviews can be misleading, since people tend to write only when they are delighted or furious, leaving the average experience unreported. This does not mean that reviews are useless. Reading several comments with moderate ratings, and looking for specific details rather than strong emotions, usually gives a more accurate picture.')
  returning id, level
)
insert into questions (skill, level, topic, purpose, prompt, options, correct_option, explanation, learning_outcome, passage_id)
select 'reading', passage.level, v.topic, 'practice', v.prompt, v.options, v.correct_option, v.explanation, v.learning_outcome, passage.id
from passage, (values
  ('reasons', 'According to the text, why do people tend to trust reviews?',
   array['Websites check every comment', 'Experts write most of them', 'They seem to come from people who do not benefit', 'They are usually very detailed'], 2,
   'İnsanlar, yorumların hiçbir çıkarı olmayan sıradan kişilerden geldiğini düşündüğü için güveniyor: "with nothing to gain".', 'Metindeki sebep-sonuç ilişkisini anlar.'),
  ('inference', 'Why can genuine reviews still give the wrong impression?',
   array['They are often out of date', 'People with average experiences rarely write', 'They are written too quickly', 'Businesses delete them'], 1,
   'İnsanlar genelde çok memnun ya da çok kızgın olduklarında yazıyor; ortalama deneyimler yazılmıyor.', 'Metinden çıkarım yapar.'),
  ('opinions', 'What does the writer recommend?',
   array['Looking for specific details in moderate reviews', 'Ignoring online reviews completely', 'Trusting only the highest ratings', 'Asking businesses for more information'], 0,
   'Yazar, orta puanlı birkaç yorumu okuyup somut ayrıntılara bakmayı öneriyor.', 'Metindeki görüşleri ayırt eder.')
) as v (topic, prompt, options, correct_option, explanation, learning_outcome)
;

with passage as (
  insert into reading_passages (level, title, body) values
  ('B2', 'Why Cities Are Planting Trees',
   'As summers become hotter, many cities are turning to one of the oldest cooling technologies available: trees. Streets lined with mature trees can be several degrees cooler than those without, because leaves provide shade and release water into the air. Trees also absorb rainwater, which lowers the risk of flooding. Nevertheless, planting programmes do not always succeed. Young trees need regular watering for their first few years, and a considerable number die because funding covers planting but not care. Critics also note that wealthier neighbourhoods often receive more trees than poorer ones, even though the latter tend to suffer more from the heat. For such projects to be fair as well as effective, planners need to think about where trees go and who will look after them.')
  returning id, level
)
insert into questions (skill, level, topic, purpose, prompt, options, correct_option, explanation, learning_outcome, passage_id)
select 'reading', passage.level, v.topic, 'practice', v.prompt, v.options, v.correct_option, v.explanation, v.learning_outcome, passage.id
from passage, (values
  ('detail', 'Why do many young trees die?',
   array['The summers are too short', 'There is too much rain', 'They are planted too close together', 'There is no money for looking after them'], 3,
   'Bütçe dikimi karşılıyor ama bakımı karşılamıyor: "funding covers planting but not care".', 'Metindeki ayrıntıları bulur.'),
  ('vocabulary in context', 'In the text, "the latter" refers to',
   array['young trees', 'poorer neighbourhoods', 'planting programmes', 'wealthier neighbourhoods'], 1,
   '"The latter" iki şeyden ikinci söylenene gönderme yapar; burada yoksul mahalleler.', 'Kelimenin anlamını bağlamdan çıkarır.'),
  ('main idea', 'What is the writer''s main point?',
   array['Tree planting works best when it is planned fairly and trees are cared for', 'Cities should stop planting trees', 'Trees are more expensive than other cooling methods', 'Only hot cities need trees'], 0,
   'Son cümle ana fikri özetliyor: hem adil dağılım hem de bakım düşünülmeli.', 'Metnin ana fikrini belirler.')
) as v (topic, prompt, options, correct_option, explanation, learning_outcome)
;

with passage as (
  insert into reading_passages (level, title, body) values
  ('C1', 'The Myth of Multitasking',
   'Many professionals take pride in their ability to multitask, yet cognitive scientists have long been sceptical. What we experience as doing two things at once is, in most cases, rapid switching between tasks, and each switch carries a small cost: attention must be withdrawn from one activity and re-established on another. Individually, these costs are trivial; accumulated over a working day, they can be substantial. More troubling still, those who multitask most frequently are often the least aware of how much their performance suffers. This is not to say that tasks can never be combined. Walking while talking poses little difficulty, since one of the two is largely automatic. The trouble begins when both activities compete for the same limited mental resources.')
  returning id, level
)
insert into questions (skill, level, topic, purpose, prompt, options, correct_option, explanation, learning_outcome, passage_id)
select 'reading', passage.level, v.topic, 'practice', v.prompt, v.options, v.correct_option, v.explanation, v.learning_outcome, passage.id
from passage, (values
  ('main idea', 'What does the writer argue about multitasking?',
   array['It is a skill that improves with practice', 'It is usually fast switching that reduces performance', 'It is only possible for professionals', 'It saves time over a whole day'], 1,
   'Yazara göre çoklu görev aslında görevler arasında hızlı geçiştir ve her geçişin bir bedeli vardır.', 'Metnin ana fikrini belirler.'),
  ('inference', 'What can be inferred about people who multitask a lot?',
   array['They tend to overestimate how well they do it', 'They usually choose automatic tasks', 'They are more productive than others', 'They are sceptical about research'], 0,
   'Performanslarının ne kadar düştüğünün en az farkında olanlar onlar; yani kendilerini olduğundan iyi görüyorlar.', 'Metinden çıkarım yapar.'),
  ('reasons', 'Why is walking while talking given as an example?',
   array['To show that all multitasking is harmful', 'To prove that walking improves attention', 'To suggest that people should talk less', 'To show that tasks can be combined when one is automatic'], 3,
   'Örnek, görevlerden biri otomatikse ikisinin birlikte yapılabileceğini gösteriyor.', 'Metindeki sebep-sonuç ilişkisini anlar.')
) as v (topic, prompt, options, correct_option, explanation, learning_outcome)
;

with passage as (
  insert into reading_passages (level, title, body) values
  ('C1', 'Languages on the Brink',
   'Of the roughly seven thousand languages spoken today, a large proportion may fall silent within a few generations. The process is seldom dramatic. Parents, often with the best of intentions, choose to raise their children in a dominant language that promises better prospects, and within decades the ancestral tongue survives only among the elderly. Some commentators regard this as an inevitable, even beneficial, consequence of globalisation, arguing that a shared language fosters understanding. Linguists tend to counter that the argument rests on a false choice: people are perfectly capable of mastering a global language without relinquishing their own. What is lost, they maintain, is not merely a set of words but a body of knowledge about medicine, landscape and history that was never written down.')
  returning id, level
)
insert into questions (skill, level, topic, purpose, prompt, options, correct_option, explanation, learning_outcome, passage_id)
select 'reading', passage.level, v.topic, 'practice', v.prompt, v.options, v.correct_option, v.explanation, v.learning_outcome, passage.id
from passage, (values
  ('detail', 'According to the text, why do parents stop passing on their language?',
   array['They are forced to by schools', 'They have forgotten it themselves', 'They want better opportunities for their children', 'They consider it too difficult'], 2,
   'Ebeveynler, daha iyi imkânlar vadeden baskın dili iyi niyetle tercih ediyor: "promises better prospects".', 'Metindeki ayrıntıları bulur.'),
  ('vocabulary in context', 'In the text, "relinquishing" is closest in meaning to',
   array['giving up', 'improving', 'translating', 'recording'], 0,
   '"Relinquish" vazgeçmek, bırakmak demektir: kendi dillerinden vazgeçmeden küresel dili öğrenebilirler.', 'Kelimenin anlamını bağlamdan çıkarır.'),
  ('opinions', 'What do linguists think is wrong with the "shared language" argument?',
   array['It ignores the cost of teaching', 'It assumes people must choose one language', 'It exaggerates the number of languages', 'It focuses only on the elderly'], 1,
   'Dilbilimcilere göre bu "yanlış bir ikilem": insanlar iki dili birden bilebilir.', 'Metindeki görüşleri ayırt eder.')
) as v (topic, prompt, options, correct_option, explanation, learning_outcome)
;

with passage as (
  insert into reading_passages (level, title, body) values
  ('C2', 'The Comfort of Certainty',
   'There is something seductive about a confident answer. Faced with a forecaster who speaks in probabilities and another who deals in certainties, audiences reliably gravitate towards the latter, irrespective of their respective track records. The preference is understandable, for doubt is uncomfortable and decisions must be made; yet it creates a perverse incentive. Experts who candidly acknowledge the limits of their knowledge risk being dismissed as evasive, whereas those who overstate their case are rewarded with attention. The remedy, if there is one, lies less in admonishing experts than in cultivating an audience that hears "it depends" not as an admission of ignorance but as a mark of intellectual honesty.')
  returning id, level
)
insert into questions (skill, level, topic, purpose, prompt, options, correct_option, explanation, learning_outcome, passage_id)
select 'reading', passage.level, v.topic, 'practice', v.prompt, v.options, v.correct_option, v.explanation, v.learning_outcome, passage.id
from passage, (values
  ('inference', 'What is the "perverse incentive" described in the text?',
   array['Audiences are paid to listen', 'Experts are encouraged to sound more certain than they should', 'Forecasters avoid difficult subjects', 'Accurate experts receive more attention'], 1,
   'İddialarını abartanlar ilgiyle ödüllendirildiği için uzmanlar olduğundan daha emin görünmeye teşvik ediliyor.', 'Metinden çıkarım yapar.'),
  ('vocabulary in context', 'In the text, "evasive" suggests that the experts appear to be',
   array['overconfident', 'poorly educated', 'unusually generous', 'avoiding a direct answer'], 3,
   '"Evasive" kaçamak yanıt veren demektir: sınırlarını kabul eden uzman, soruyu geçiştiriyor sanılıyor.', 'Kelimenin anlamını bağlamdan çıkarır.'),
  ('main idea', 'Where does the writer think the solution mainly lies?',
   array['In changing how audiences interpret uncertainty', 'In punishing inaccurate experts', 'In banning predictions', 'In training experts to be more persuasive'], 0,
   'Yazara göre çözüm, "duruma göre değişir" cevabını dürüstlük sayan bir dinleyici kitlesi yetiştirmekte.', 'Metnin ana fikrini belirler.')
) as v (topic, prompt, options, correct_option, explanation, learning_outcome)
;

with passage as (
  insert into reading_passages (level, title, body) values
  ('C2', 'On Restoring Old Buildings',
   'To restore a building is, inevitably, to take a position on its past. A cathedral altered in every century since its foundation has no single original state to which it might be returned; to strip away later additions in pursuit of an imagined purity is to destroy one history for the sake of another. Purists of the opposite persuasion, who would have us do nothing but arrest decay, escape this charge only to invite a different one: a ruin carefully frozen at an arbitrary moment is scarcely less artificial. Perhaps the most defensible approach is also the most modest, namely to intervene sparingly, to make each intervention legible, and to concede that our own judgements will one day look as dated as those we now deplore.')
  returning id, level
)
insert into questions (skill, level, topic, purpose, prompt, options, correct_option, explanation, learning_outcome, passage_id)
select 'reading', passage.level, v.topic, 'practice', v.prompt, v.options, v.correct_option, v.explanation, v.learning_outcome, passage.id
from passage, (values
  ('inference', 'Why does the writer mention a cathedral altered in every century?',
   array['To praise medieval builders', 'To argue that cathedrals should be rebuilt', 'To show that there may be no single original state', 'To explain why restoration is expensive'], 2,
   'Her yüzyılda değişen bir yapının dönülecek tek bir "özgün hâli" yoktur; örnek bunu gösteriyor.', 'Metinden çıkarım yapar.'),
  ('opinions', 'What is the writer''s view of simply preventing further decay?',
   array['It is also artificial', 'It is the only honest approach', 'It is cheaper but slower', 'It is favoured by most architects'], 0,
   'Rastgele bir anda dondurulmuş bir harabe de yapaydır: "scarcely less artificial".', 'Metindeki görüşleri ayırt eder.'),
  ('main idea', 'Which approach does the writer find most defensible?',
   array['Returning buildings to their earliest form', 'Leaving buildings completely untouched', 'Replacing old parts with exact copies', 'Making limited changes that can be recognised as such'], 3,
   'Yazar az müdahaleyi ve her müdahalenin açıkça görülebilmesini savunuyor: "intervene sparingly ... legible".', 'Metnin ana fikrini belirler.')
) as v (topic, prompt, options, correct_option, explanation, learning_outcome)
;

commit;

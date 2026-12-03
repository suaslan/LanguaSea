-- 004_grammar_explanations.sql – RAG için doğrulanmış dil bilgisi anlatım havuzu
--
-- Bu dosya ne işe yarar?
-- - grammar_explanations tablosunu oluşturur ve soru havuzundaki 18 grammar konusu için
--   kısa Türkçe anlatımları ekler.
-- - Writing Assistant bir hatayı konu etiketiyle işaretlediğinde açıklama buradan alınır;
--   yapay zekâ kendi hafızasından kural uydurmaz (README 6.3, 6.7).
-- - Supabase SQL Editor'de BİR KEZ çalıştırılır.
--
-- Notlar:
-- - topic değerleri questions.topic ile birebir aynıdır (tek konu dili).
-- - İçerik ekip tarafından yazılmış taslaktır; ekipçe gözden geçirilmelidir (README 4.6, 6.3
--   "editoryal olarak doğrulanmış"). Telifli kaynaklardan metin kopyalanmamıştır.

begin;

create table grammar_explanations (
  id bigint generated always as identity primary key,
  topic text not null unique,
  level text not null check (level in ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
  title text not null,               -- Türkçe başlık
  rule text not null,                -- kural (Türkçe)
  examples text[] not null,          -- İngilizce örnek cümleler
  common_mistake text not null,      -- sık yapılan hata ve doğrusu
  source text not null default 'LanguaSea ekibi (taslak, gözden geçirilecek)',
  created_at timestamptz not null default now()
);

alter table grammar_explanations enable row level security;

insert into grammar_explanations (topic, level, title, rule, examples, common_mistake) values

('verb be', 'A1', '"Be" fiili (am / is / are)',
 'Be fiili kim olduğumuzu, nerede olduğumuzu ve nasıl olduğumuzu anlatır. Özneye göre değişir: I → am; he / she / it → is; you / we / they → are. Olumsuzda fiilden sonra not gelir (is not = isn''t), soruda fiil özneden önceye geçer (Are you...?).',
 array['I am a student.', 'She is at home.', 'They aren''t tired.', 'Is he your brother?'],
 'Yanlış: "She are happy." → Doğru: "She is happy." / Yanlış: "I student." (be fiili unutulmuş) → Doğru: "I am a student."'),

('present simple', 'A1', 'Geniş zaman (present simple)',
 'Alışkanlıkları, rutinleri ve genel doğruları anlatır. He / she / it öznelerinde fiile -s veya -es eklenir (works, goes). Olumsuz ve soru cümlelerinde do / does kullanılır; does kullanınca fiil yalın hâline döner (Does she work?).',
 array['I get up at seven every day.', 'He works in a bank.', 'Water boils at 100 degrees.', 'She doesn''t like coffee.'],
 'Yanlış: "He work every day." → Doğru: "He works every day." / Yanlış: "Does she works?" → Doğru: "Does she work?"'),

('there is / there are', 'A1', 'There is / There are (... var)',
 'Bir yerde bir şeyin var olduğunu söylemek için kullanılır. Tekil ve sayılamayan isimlerle there is, çoğul isimlerle there are gelir. Olumsuzu there isn''t / there aren''t, sorusu Is there...? / Are there...? şeklindedir.',
 array['There is a book on the table.', 'There are two windows in my room.', 'There isn''t any milk.', 'Are there any shops near here?'],
 'Yanlış: "There is three chairs." → Doğru: "There are three chairs." / Yanlış: "It has a park near my house." (Türkçeden çeviri) → Doğru: "There is a park near my house."'),

('past simple', 'A2', 'Geçmiş zaman (past simple)',
 'Geçmişte başlayıp bitmiş eylemleri anlatır; çoğunlukla yesterday, last week, ago, in 2020 gibi zaman ifadeleriyle gelir. Düzenli fiillere -ed eklenir (worked); düzensiz fiillerin kendi hâli vardır (go → went, see → saw). Olumsuz ve soruda did kullanılır ve fiil yalın hâline döner (Did you go?).',
 array['I visited my grandparents last weekend.', 'We went to Antalya two years ago.', 'She didn''t call me yesterday.', 'Did you see the film?'],
 'Yanlış: "I go to Antalya last summer." → Doğru: "I went to Antalya last summer." / Yanlış: "Did you went?" → Doğru: "Did you go?"'),

('be going to', 'A2', 'Be going to (gelecek planları)',
 'Önceden verilmiş kararları ve planları ya da şu anki işaretlere dayanan tahminleri anlatır. Yapı: am / is / are + going to + fiilin yalın hâli.',
 array['I am going to visit my aunt this weekend.', 'We are going to have a picnic on Sunday.', 'Look at the clouds. It is going to rain.'],
 'Yanlış: "I going to travel." (be fiili eksik) → Doğru: "I am going to travel." / Yanlış: "She is going to visits." → Doğru: "She is going to visit."'),

('comparatives', 'A2', 'Karşılaştırma sıfatları (comparatives)',
 'İki şeyi karşılaştırmak için kullanılır. Kısa sıfatlara -er eklenir (cheap → cheaper), uzun sıfatların önüne more gelir (expensive → more expensive). Karşılaştırılan şeyden önce than kullanılır. Düzensiz olanlar: good → better, bad → worse.',
 array['My brother is taller than me.', 'This phone is more expensive than that one.', 'Today is better than yesterday.'],
 'Yanlış: "more cheaper" → Doğru: "cheaper" / Yanlış: "She is taller from me." → Doğru: "She is taller than me." / Yanlış: "gooder" → Doğru: "better"'),

('first conditional', 'B1', 'Birinci tip koşul (first conditional)',
 'Gelecekte gerçekleşmesi olası bir durumu ve sonucunu anlatır. Yapı: If + geniş zaman, will + fiil. If ile başlayan kısımda will kullanılmaz.',
 array['If it rains, we will stay at home.', 'If you study, you will pass the exam.', 'I will call you if I have time.'],
 'Yanlış: "If it will rain, we will stay at home." → Doğru: "If it rains, we will stay at home."'),

('past continuous', 'B1', 'Geçmişte süren eylem (past continuous)',
 'Geçmişte belirli bir anda devam etmekte olan eylemi anlatır. Yapı: was / were + fiil-ing. Sıklıkla kısa bir olay (past simple) ile birlikte kullanılır: uzun eylem past continuous, araya giren olay past simple olur.',
 array['I was watching TV at 9 pm.', 'We were walking home when it started to rain.', 'She was cooking while I was cleaning.'],
 'Yanlış: "I was watch TV when you called." → Doğru: "I was watching TV when you called." / Yanlış: "When I was arriving, he left." → Doğru: "When I arrived, he was leaving."'),

('present perfect', 'B1', 'Yakın geçmiş / deneyim (present perfect)',
 'Zamanı belirtilmeyen geçmiş deneyimleri, etkisi şimdiye uzanan olayları ve hâlâ devam eden durumları anlatır. Yapı: have / has + fiilin 3. hâli. ever, never, already, yet, just, for, since ile sık kullanılır. Belirli bir geçmiş zaman (yesterday, last year) varsa past simple kullanılır.',
 array['I have visited London twice.', 'She has just finished her homework.', 'We have lived here since 2019.', 'Have you ever eaten sushi?'],
 'Yanlış: "I have seen him yesterday." → Doğru: "I saw him yesterday." / Yanlış: "I live here for five years." → Doğru: "I have lived here for five years."'),

('passive with modals', 'B2', 'Modal fiillerle edilgen yapı',
 'Eylemi yapanın değil eylemin önemli olduğu durumlarda, can, must, should, will, might gibi modal fiillerle edilgen yapı kurulur. Yapı: modal + be + fiilin 3. hâli.',
 array['The report must be finished by Friday.', 'This problem can be solved easily.', 'The meeting will be held online.'],
 'Yanlış: "The form must be fill in." → Doğru: "The form must be filled in." / Yanlış: "It can solved." (be eksik) → Doğru: "It can be solved."'),

('reported speech', 'B2', 'Dolaylı anlatım (reported speech)',
 'Birinin söylediğini aktarırken, aktarma fiili geçmiş zamandaysa (said, told) zamanlar genellikle bir adım geriye kayar: am → was, will → would, have done → had done. Zamir ve zaman ifadeleri de değişir (today → that day). told her ardından kişi gelir; said ardından doğrudan kişi gelmez.',
 array['"I am tired." → She said (that) she was tired.', '"I will help you." → He told me he would help me.', 'She asked me where I lived.'],
 'Yanlış: "He said me that..." → Doğru: "He told me that..." / Yanlış: "She asked where did I live." → Doğru: "She asked where I lived."'),

('third conditional', 'B2', 'Üçüncü tip koşul (third conditional)',
 'Geçmişte gerçekleşmemiş bir durumu ve onun hayalî sonucunu anlatır; pişmanlık veya eleştiri bildirir. Yapı: If + had + fiilin 3. hâli, would have + fiilin 3. hâli.',
 array['If I had studied, I would have passed the exam.', 'If we had left earlier, we wouldn''t have missed the train.'],
 'Yanlış: "If I would have known, I would have come." → Doğru: "If I had known, I would have come."'),

('inversion', 'C1', 'Devrik yapı (inversion)',
 'Vurgu için olumsuz veya kısıtlayıcı bir zarf (never, rarely, seldom, not only, hardly) cümlenin başına alındığında yardımcı fiil özneden önce gelir, tıpkı soru cümlesinde olduğu gibi. Resmî ve edebî dilde kullanılır.',
 array['Never have I seen such a beautiful view.', 'Not only did she win, but she also broke the record.', 'Rarely do we get such an opportunity.'],
 'Yanlış: "Never I have seen such a view." → Doğru: "Never have I seen such a view." / Yanlış: "Not only she won..." → Doğru: "Not only did she win..."'),

('mixed conditional', 'C1', 'Karma koşul (mixed conditional)',
 'Koşul ve sonuç farklı zamanlara aittir. En yaygın biçim: geçmişteki bir durumun şimdiki sonucu. Yapı: If + had + fiilin 3. hâli, would + fiil (şimdi). Ters yönde de kurulabilir: If + geçmiş zaman (şimdiki durum), would have + fiilin 3. hâli (geçmiş sonuç).',
 array['If I had taken that job, I would live in Berlin now.', 'If she were more careful, she wouldn''t have made that mistake.'],
 'Yanlış: "If I had taken that job, I would have lived in Berlin now." (now ile would have uyuşmaz) → Doğru: "If I had taken that job, I would live in Berlin now."'),

('would rather', 'C1', 'Would rather (tercih bildirme)',
 'Tercih bildirir. Kendi tercihimiz için: would rather + fiilin yalın hâli (to kullanılmaz). Başkasının ne yapmasını tercih ettiğimizi söylerken: would rather + kişi + geçmiş zaman (anlam şimdiki zamandır). Karşılaştırmada than kullanılır.',
 array['I would rather stay at home tonight.', 'I''d rather walk than take the bus.', 'I''d rather you didn''t tell anyone.'],
 'Yanlış: "I would rather to stay." → Doğru: "I would rather stay." / Yanlış: "I''d rather you don''t smoke here." → Doğru: "I''d rather you didn''t smoke here."'),

('inversion with little', 'C2', 'Little ile devrik yapı',
 'Little cümle başına geldiğinde "hiç farkında değildi / hiç bilmiyordu" anlamında güçlü bir vurgu yapar ve ardından devrik yapı gelir: Little + yardımcı fiil + özne + fiil. Genellikle know, realise, suspect, expect gibi fiillerle kullanılır.',
 array['Little did she know that her life was about to change.', 'Little did they realise how serious the situation was.'],
 'Yanlış: "Little she knew that..." → Doğru: "Little did she know that..." / Yanlış: "Little did she knew..." → Doğru: "Little did she know..."'),

('inverted conditional', 'C2', 'Devrik koşul cümlesi (if olmadan)',
 'Resmî dilde if atılıp yardımcı fiil başa alınarak koşul kurulabilir: Had I known... (= If I had known), Should you need... (= If you should need), Were I you... (= If I were you).',
 array['Had I known about the problem, I would have helped.', 'Should you have any questions, please contact us.', 'Were I in your position, I would accept the offer.'],
 'Yanlış: "If had I known..." (if ve devrik yapı birlikte) → Doğru: "Had I known..." / Yanlış: "Was I you..." → Doğru: "Were I you..."'),

('subjunctive', 'C2', 'Dilek kipi (subjunctive)',
 'Resmî dilde suggest, recommend, insist, demand gibi fiillerden ve essential, vital, important gibi sıfatlardan sonra gelen that cümlesinde fiil, özne ne olursa olsun yalın hâlde kullanılır (he go, she be). Olumsuzu not + fiil şeklindedir.',
 array['The doctor recommended that he rest for a week.', 'It is essential that every student be on time.', 'They insisted that she not leave early.'],
 'Yanlış: "I suggest that he goes to the doctor." (resmî dilde) → Doğru: "I suggest that he go to the doctor." / Yanlış: "It is vital that she is informed." → Doğru: "It is vital that she be informed."');

commit;

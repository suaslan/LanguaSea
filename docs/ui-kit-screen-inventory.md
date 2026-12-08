# LanguaSea UI Kit ekran envanteri

Bu envanter, `LanguaSea UI Kit.pdf` içindeki 30 ekranı mevcut Flutter ve FastAPI çalışma ağacıyla eşleştirir. PDF'nin 30 sayfası görsel olarak incelendi; sayfa kapsamı kaynak dosyalarla karşılaştırıldı. Uygulama çalışan bir oturumda render edilmediği için piksel düzeyinde/cihaz üzerinde görsel doğrulama tamamlanmadı. Açık renkli referans tasarım, Deep Sea Expedition temasına dönüştürülmeli; örnek UI metrikleri gerçek kullanıcı ilerlemesi sayılmamalıdır.

Durumlar: **Mevcut** = route/arayüz ve işlevsel davranış var; **Kısmi** = akışın bir parçası var fakat bazı davranış/veri kaynakları eksik; **Eksik** = kullanılabilir karşılığı yok.

| PDF | Ekran / akış | Durum | Mevcut dosyalar ve bulgu |
|---:|---|---|---|
| 1 | Splash | Mevcut | `lib/features/splash/presentation/splash_screen.dart`; oturum/profil durumuna göre auth, onboarding, assessment veya home akışı. |
| 2 | Login | Mevcut | `lib/features/auth/presentation/login_screen.dart`; Supabase Auth ve form durumları. |
| 3 | Register | Mevcut | `lib/features/auth/presentation/register_screen.dart`; Supabase kayıt ve doğrulama. |
| 4 | Onboarding: öğrenme amaçları | Mevcut | `lib/features/onboarding/presentation/onboarding_screen.dart`, `lib/features/onboarding/data/profile_repository.dart`; çoklu seçim ve profile kaydetme. |
| 5 | Onboarding: günlük süre | Mevcut | Aynı onboarding ekranı; 10/15/30/60 ve 5–240 dk özel süre. |
| 6 | Onboarding: açıklama dili | Mevcut | Aynı onboarding ekranı; Türkçe/İngilizce tercihi profile kaydediliyor. |
| 7 | Onboarding: bilinen seviye | Mevcut | Aynı onboarding ekranı; A1–C2 veya bilmiyorum, profile kaydediliyor. |
| 8 | Assessment tanıtımı | Mevcut | `lib/features/assessment/presentation/assessment_screen.dart`; backend test oturumu başlatma. |
| 9 | Grammar soruları | Mevcut | `assessment_questions_screen.dart`, `backend/app/assessments.py`, `backend/sql/seed_questions.sql`; API soruları, bilmiyorum cevabı ve oturum kimliği taşıyan korumalı `/assessment/questions/:sessionId` deep link'i. |
| 10 | Reading/metin soruları | Mevcut | Aynı soru ekranı ve backend; passage bağlantısı mevcut. Test kapsamı grammar, vocabulary ve reading ile sınırlı. |
| 11 | Assessment sonucu | Mevcut | `lib/features/assessment/presentation/assessment_result_screen.dart`; gerçek API'den tahmini beceri seviyeleri. Yalnız ölçülen beceriler güncelleniyor. |
| 12 | Home ve beceri keşfi | Kısmi | `lib/features/home/presentation/home_screen.dart`; profil metadata'sından kullanıcı adıyla selamlama, günlük süre, Writing/Vocabulary kısa yolları, altı beceri kartı ve beş tab var. Konu önerisi için gerçek veri yok mesajı gösteriliyor; öneri kaynağı yok. Alt tablar GoRouter URL'siyle eşleşiyor. |
| 13 | Beceri detayı/keşif rotası | Kısmi | `lib/features/skills/presentation/skill_detail_screen.dart`, `skill_expedition_screen.dart`; beceri bazlı gerçek CEFR seviyesi ve veri yok durumu var. Konu ustalığı/kilitler/sıradaki konular için backend verisi yok; keşif rotası bu nedenle bilgi mesajı gösteriyor. |
| 14 | Writing görev listesi ve CEFR filtresi | Mevcut | `lib/features/writing/presentation/writing_screen.dart`, `writing_task_card.dart`, `writing_repository.dart`; API görevleri, her kullanıcı için CEFR filtresi (ölçülen seviye başlangıç seçimi), serbest yazı ve taslak listesi. |
| 15 | Writing görev açıklaması ve editör | Mevcut | `writing_task_detail_screen.dart`, `writing_editor.dart`; yönerge, örnek, kelime sayacı/sınırı, taslak kaydı ve API gönderimi. |
| 16 | AI değerlendirme bilgilendirmesi | Mevcut | `writing_task_detail_screen.dart`; profil izni kontrolü ve gönderimden önce açık onay. |
| 17 | Değerlendirme yükleniyor | Mevcut | Aynı dosyada modal yükleme durumu ve gerçek değerlendirme isteği. Ayrı route değil. |
| 18 | Writing geri bildirimi | Mevcut | `writing_result_screen.dart`, `writing_feedback_card.dart`, `backend/app/writing.py`, `writing_evaluation.py`; gerçek yanıt, metrikler ve hata/boş yanıt ayrımı. CEFR otomatik artırılmıyor. |
| 19 | Düzeltmeler ve gramer kuralı | Mevcut (değerlendirme içeriğiyle sınırlı) | `writing_feedback_card.dart`, `writing_grammar_rule_screen.dart`, `app_router.dart`; geri bildirimdeki düzeltme kaydına korumalı deep link açar. Açıklama, kullanıcı hatası, düzeltilmiş örnek ve doğal alternatif yalnızca gerçek AI yanıtından gelir; içerik yoksa eksiklik açıkça gösterilir. Değerlendirme isteği, profilin Türkçe/English tercihini AI açıklamalarına aktarır. Ayrı bir Grammar Coach/kural kataloğu bulunmadığından genel örnek veya yaygın hata içeriği uydurulmaz. |
| 20 | Günlük Writing hakkı doldu | Ürün kararıyla kapsam dışı | Kullanıcı günlük kota uygulanmamasını seçti. Kota tablosu/endpoint'i/arayüzü ve sayaç eklenmiyor; sahte sayaç gösterilmiyor. |
| 21 | AI değerlendirme hatası/tekrar dene | Kısmi | `writing_task_detail_screen.dart` API hatasını kullanıcıya gösterip metni koruyor; ayrı hata ekranı/özel tekrar akışı yok. |
| 22 | Kelime sınırı aşımı | Mevcut | `writing_editor.dart`, `writing_task_detail_screen.dart`, `backend/app/writing.py`; UI ve backend limit dışı metni reddediyor. |
| 23 | Günlük kelime tekrarı girişi | Mevcut | `lib/features/vocabulary/presentation/vocabulary_screen.dart`, `backend/app/vocabulary.py`; gerçek kullanıcı istatistikleri ve çalışma oturumu bağlantısı. |
| 24 | Kelime kartı kapalı | Mevcut | `vocabulary_review_screen.dart`; havuzdan değil, oturumdaki zamanı gelmiş kullanıcı kelimelerinden kart gösteriyor. |
| 25 | Kelime kartı açık | Mevcut | Aynı ekran; anlam, örnek, CEFR ve `vocabulary_speech.dart` ile telaffuz. |
| 26 | Günlük tekrar tamamlandı | Mevcut | Aynı ekran; tamamlanma/yeni oturum davranışı ve yanıtların sunucuya kaydı. |
| 27 | Kelime havuzu ve listeye ekleme | Mevcut | `vocabulary_screen.dart`, `vocabulary_repository.dart`, `backend/app/vocabulary.py`; CEFR filtresi ve kalıcı kişisel liste. Havuz sözcükleri migration seed'idir, kullanıcı ilerlemesi değildir. |
| 28 | Kişisel kelimeler ve öğrenme durumu | Mevcut | `vocabulary_screen.dart`; CEFR/durum filtreleri ve listeden kaldırma. `user_vocabulary` ve `vocabulary_reviews` aralıklı tekrar verisini saklıyor. |
| 29 | Progress | Kısmi | `lib/features/progress/presentation/progress_screen.dart`, `progress_activity_sections.dart`, `backend/app/progress.py`; altı beceri, gerçek Writing sayıları/ortalamalar/grafik/son yazılar ve Vocabulary durumu/hatırlama oranı var. PDF'deki konu yüzdeleri örnek veridir; konu ustalığı endpoint'te boş liste, beceri bazlı etkinlik ve günlük çalışma kaydı yok. Veri yok durumları gösteriliyor, örnek yüzdeler üretilmiyor. |
| 30 | Profile | Kısmi | `lib/features/profile/presentation/profile_screen.dart`, `profile_edit_screen.dart`, `backend/app/profiles.py`; email/ad, onboarding tercihleri, altı beceri, gizlilik anahtarı ve çıkış. Supabase metadata adı ile profil tercihi kaydediliyor. Kullanıcı tarafından CEFR beceri seviyeleri düzenlenemiyor; gizlilik ayarı AI yazı değerlendirmesi ile sınırlı. |

## Mevcut mimari ve veri kaynakları

- Flutter route tanımları `lib/app/router/app_router.dart` ve `app_routes.dart` içinde; auth yönlendirmesi var. `/progress`, `/writing`, `/vocabulary`, `/profile` deep link'leri aynı Home tab çerçevesinde ilgili sekmeyi açıyor; alt sekme seçimi de URL'yi güncelliyor. Assessment soru route'u session ID taşır ve giriş gerektirir.
- Riverpod repository/provider'ları profile, assessment, Writing, Vocabulary ve Progress için mevcut. Supabase Auth UI ile API isteklerindeki JWT kimliği ayrıdır; backend endpoint'leri `get_current_user_id` bağımlılığıyla kullanıcı sahipliğini denetler.
- Backend router'ları `backend/app/main.py` üzerinden profile, assessment, Writing, Vocabulary ve Progress için ekleniyor. Migration'lar `backend/sql/migrations/`; assessment seed'i `backend/sql/seed_questions.sql`.
- Vocabulary pool içerikleri ortak migration seed verisidir. Kullanıcının kaydettiği kelime/cevap/tekrar durumu `user_vocabulary` ve `vocabulary_reviews` kayıtlarıdır.
- Writing'in 18 görevli API'si, JWT kullanıcı sahipliği, taslaklar, kelime sınırı ve gerçek AI değerlendirmesi mevcut; mevcut akış korunmalı. Başarısız AI isteği başarı gibi sunulmamalı.
- Progress'teki `topic_masteries` şu an boş; konu ilerlemesi ya da beceriye özel pratik kayıtları gerçek veri değildir ve üretilmemelidir.
- `LanguaSea UI Kit.pdf` kullanıcı tarafından sağlandı; 30 sayfa görsel kapsam incelemesi yukarıda kayıtlıdır. Canlı uygulama ekran görüntüsüyle son görsel karşılaştırma henüz yapılmadı.

## PDF'nin 30 sayfasına görsel kapsam incelemesi

| Sayfalar | PDF'de görülen içerik | Mevcut uygulamayla karşılaştırma |
|---|---|---|
| 1–3 | Splash, giriş ve hesap oluşturma | Auth akışları mevcut; açık referans renkleri yerine koyu deniz teması kullanılıyor. |
| 4–7 | Amaç, süre, açıklama dili ve seviye onboarding'i | Dört aşamalı form ve kalıcı profil tercihleri mevcut. |
| 8–11 | Test tanıtımı, grammar/reading soruları ve sonuç | API tabanlı soru/sonuç akışı mevcut. Yalnız gerçekten ölçülen grammar, vocabulary ve reading seviyeleri kaydediliyor. |
| 12–13 | Home, öneriler ve beceri rotası | Home ve beceri detayları mevcut. PDF'deki örnek kelime/yazı sayıları, konu listeleri, dalış metreleri ve yüzdeler gerçek kullanıcı verisi değil; uygulama bunları üretmiyor ve konu ilerlemesi için açık veri-yok durumu gösteriyor. |
| 14–22 | Writing liste, editör, onay, yükleme, feedback, düzeltme ve hata/sınır durumları | Temel görev/editör/feedback akışı gerçek API'ye bağlı. PDF'deki günlük hak sayacı ürün kararı gereği kapsam dışı. Feedback CEFR seviyesini artırmıyor. Düzeltmedeki kural bağlantısı gerçek submission kaydına açılıyor; bağımsız grammar kataloğu yok. |
| 23–28 | Vocabulary tekrar kartı, tamamlanma, havuz ve kişisel liste | Gerçek havuz, kullanıcı listesi ve sunucu taraflı aralıklı tekrar mevcut. PDF'deki sayısal örnekler kullanıcı istatistiği gibi kullanılmıyor. |
| 29–30 | Progress ve Profile | Gerçek Writing/Vocabulary/Profile verileri gösteriliyor. PDF'deki konu ustalık yüzdeleri mevcut veri modelinde yok; altı beceride ölçülmemiş olanlara seviye atanmıyor. |

Sayfa görselleri 1–30 arası kontrol edildi. Bununla birlikte, bu çalışma ortamında Supabase oturumuyla çalışan uygulamanın ekran görüntüleri alınmadığından referansla canlı Flutter render'ı arasında son cihaz/viewport karşılaştırması bekliyor.

## Configured PostgreSQL/Supabase read-only check

- Backend `.env` ile yapılandırılmış PostgreSQL bağlantısı başarılı oldu. Yalnızca `SET TRANSACTION READ ONLY` altında `information_schema` ve migration metadata'sı sorgulandı; kullanıcı tablosu satırları okunmadı ve hiçbir migration çalıştırılmadı.
- Supabase'in `auth`/`realtime`/`storage` migration kayıtları bulundu; uygulamanın `backend/sql/migrations` dosyalarını izleyen proje migration geçmişi tablosu bulunamadı.
- Uygulama şeması bu çalışma ağacındaki backend ile eşleşmiyor: `user_profiles.allow_ai_writing_evaluation` ve `writing_tasks.is_free_write` yok; `writing_feedback` ve `vocabulary_words` tabloları yok; mevcut `writing_submissions` ve vocabulary tablolarının kolonları uygulamanın beklediği şemadan farklı.
- Bu nedenle gerçek backend endpoint/Auth akışı bu veritabanına karşı çalıştırılmadı ve migration'lar kullanıcı onayı olmadan uygulanmadı. Yerel `pytest` sonuçları gerçek veritabanı doğrulaması yerine geçmez. Migration planı ve çalıştırılması için açık onay gerekir.

## Aşamalı uygulama sırası ve açık kararlar

1. Auth, onboarding ve assessment akışlarının test/route doğrulaması.
2. Home ve beceri keşfi: kullanıcı selamlaması, veri tabanlı öneriler ve deep link ile tab senkronizasyonu; konu verisi yokken açık boş durum.
3. Navigasyon: korumalı deep link, geri dönüş ve oturum yönlendirmesi testleri.
4. Writing: ayrı hata/başarı durumları ve gerçek düzeltme/kural hedefi. Günlük kota kullanıcı kararıyla uygulanmıyor.
5. Vocabulary: mevcut veritabanı tabanlı spaced repetition, havuz/listeler ve tekrar akışını testlerle doğrulama.
6. Progress ve Profile: topic mastery mevcut olana kadar açık veri-yok durumu; ölçülmeyen becerilere seviye atamama.
7. Flutter/backend testleri, regresyon ve görsel/manuel doğrulama.

## Bu çalışma turundaki aşama raporu

- **Aşama 1 tamamlandı:** Bu envanter 30 ekranı mevcut dosya ve işlevleriyle eşleştiriyor. PDF dosyası workspace'te olmadığı için görsel sayfa içeriğiyle doğrudan karşılaştırma manuel doğrulama gerektiriyor.
- **Aşama 2 tamamlandı:** Splash oturum ve profil verisine göre doğru akışa yönlendiriyor; backend profil 404'ünde onboarding açılıyor, diğer yükleme hatalarında yeniden deneme sunuluyor. Profil düzenleme testi viewport'a göre kaydırılıyor ve SwitchListTile Material katmanındaki görünürlük uyarısı giderildi.
- **Aşama 3 kısmen tamamlandı:** Home alt sekmeleri `/home`, `/writing`, `/vocabulary`, `/progress`, `/profile` yollarıyla eşleşiyor; Home kullanıcı metadata'sı varsa adıyla selamlıyor. Assessment soru route'u oturum ID'siyle deep link edilebilir ve korumalı. Beceri topic mastery/progress verisi hâlâ backend'de yok ve sahte ilerleme gösterilmiyor.
- **Aşama 4 kısmen mevcut:** Writing akışının görev, serbest yazı, her kullanıcı için CEFR filtresi, editör, taslak, bilgilendirme, yükleniyor, AI sonucu ve hata durumları var. Kullanıcı günlük kotayı reddetti; kota/limit ekranı uygulanmıyor. Değerlendirmedeki gerçek düzeltmeden kural detayına route eklendi; yeni AI değerlendirmelerinde açıklama dili profile aktarılıyor. Grammar Coach içeriği mevcut değil.
- **Aşama 5 mevcut, doğrulanıyor:** Vocabulary API, kalıcı kullanıcı kelime listesi, CEFR filtreleri, tekrar kartları ve sunucu taraflı spaced repetition var.
- **Aşama 6 kısmen mevcut:** Progress ve Profile temel alanları gerçek profile/activity verisini okuyor. Topic mastery ve bazı altı beceri ilerleme verileri oluşmadığından açık “veri yok” durumunda.
- **Aşama 7 kısmen tamamlandı:** PDF'nin 30 sayfası görsel olarak incelendi; canlı uygulama render'ı ile manuel viewport karşılaştırması bekliyor. Son doğrulama: `flutter analyze` temiz; `flutter test` 68 test geçti; backend `python -m pytest -q` 51 test geçti (AnyIO uyumluluk ve `.pytest_cache` izin uyarıları). Configured PostgreSQL/Supabase şemasına yalnızca read-only metadata sorgusu yapıldı; uygulama migration'ları çalıştırılmadı. Uzak şema yerel backend ile uyumsuz.

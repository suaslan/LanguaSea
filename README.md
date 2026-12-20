<p align="center">
  <img src="assets/images/splash/langusea_logo.png" alt="LanguaSea logosu" width="160">
</p>

<h1 align="center">LanguaSea</h1>

<p align="center">
  <b>Yapay Zekâ Destekli Kişiselleştirilmiş İngilizce Öğrenme Mobil Uygulaması</b><br>
  Mobil Programlama Dersi Bitirme Projesi
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-Dart-02569B?logo=flutter" alt="Flutter">
  <img src="https://img.shields.io/badge/Backend-FastAPI-009688?logo=fastapi" alt="FastAPI">
  <img src="https://img.shields.io/badge/DB-PostgreSQL%20(Supabase)-336791?logo=postgresql" alt="PostgreSQL">
  <img src="https://img.shields.io/badge/AI-Claude%20Haiku%205.5-D97757" alt="Claude">
  <img src="https://img.shields.io/badge/testler-237%20başarılı-brightgreen" alt="Testler">
</p>

---

## 📌 Proje Bilgileri

| | |
|---|---|
| **Proje Adı** | LanguaSea |
| **Platform** | Android / iOS / Web (Flutter) |
| **İstemci (Frontend)** | Flutter, Dart, Riverpod (MVVM ve Repository Pattern) |
| **Sunucu (Backend)** | Python, FastAPI |
| **Veritabanı ve Giriş** | PostgreSQL (Supabase – Frankfurt), Supabase Auth |
| **Yapay Zekâ** | Anthropic Claude Haiku 5.5 |
| **Sürüm Kontrolü** | Git ve GitHub |
| **Hazırlayanlar** | Sudenaz Akdaş, Elif Su Aslan |
| **Danışman** | Dilber Çetintaş |
| **Üniversite / Bölüm** | Malatya Turgut Özal Üniversitesi – Bilgisayar Mühendisliği |
| **Teslim Tarihi** | 10.12.2026 |

## 📖 İçindekiler

1. [Özet](#-özet)
2. [Problem ve Amaç](#-problem-ve-amaç)
3. [Özellikler](#-özellikler)
4. [Sistem Mimarisi](#-sistem-mimarisi)
5. [Kullanılan Teknolojiler](#-kullanılan-teknolojiler)
6. [Uygulama Modülleri ve Çalışma Mantığı](#-uygulama-modülleri-ve-çalışma-mantığı)
7. [Arayüz Tasarımı](#-arayüz-tasarımı)
8. [Güvenlik ve Veri Gizliliği](#-güvenlik-ve-veri-gizliliği)
9. [Kurulum ve Çalıştırma](#-kurulum-ve-çalıştırma)
10. [Testler](#-testler)
11. [Karşılaşılan Sorunlar ve Çözümleri](#-karşılaşılan-sorunlar-ve-çözümleri)
12. [Sınırlılıklar ve Gelecek Çalışmalar](#-sınırlılıklar-ve-gelecek-çalışmalar)
13. [Proje Klasör Yapısı](#-proje-klasör-yapısı)
14. [Kaynakça](#-kaynakça)

---

## 📝 Özet

**LanguaSea**, İngilizce öğrenen kullanıcıların kendi eksiklerine göre çalışabilmesini sağlamak amacıyla geliştirilen, Flutter tabanlı bir mobil öğrenme uygulamasıdır. Geleneksel dil uygulamalarında herkese aynı sırayla ve standart içerik sunulması, farklı becerilerde farklı seviyelere sahip kullanıcılar için verimi düşürmektedir. Bu projede, kullanıcının seviyesini ve hata yaptığı konuları takip ederek öğrenme sürecini kişiselleştiren bir sistem hedeflenmiştir.

Uygulama; **Grammar, Vocabulary, Reading, Listening, Writing ve Speaking** olmak üzere altı temel beceri dikkate alınarak planlanmıştır. Mevcut sürümde başlangıç seviye testi, yapay zekâ destekli yazma değerlendirme, Grammar Coach, aralıklı tekrar (SRS) temelli kelime çalışması, günlük plan ve haftalık ilerleme ekranları çalışır durumdadır.

Geliştirme sürecinin sonunda sunucu tarafında **143**, Flutter tarafında **94** olmak üzere toplam **237 otomatik test** başarıyla geçmiş ve statik kod analizinde hata alınmamıştır. KVKK ve GDPR ilkeleri gözetilerek yapay zekâ kullanım onayı ve veri silme özellikleri eklenmiş, fiziksel Android cihazda test edilen APK çıktısı alınmıştır.

## 🎯 Problem ve Amaç

### Problem

İngilizce öğrenen kişilerin bütün dil becerileri aynı hızda gelişmez. Örneğin okuma becerisi B2 düzeyinde olan bir öğrenci, yazma konusunda A2 düzeyinde kalabilir. Birçok mobil uygulamada kullanıcıya tek bir genel seviye atanması ve herkesin aynı ders sırasını takip etmesi; kişinin bildiği konularda vakit kaybetmesine, zorlandığı alanlarda ise yeterince pratik yapamamasına yol açar.

Yapay zekâ kullanan uygulamalarda ise dil modellerinin kontrolsüz kullanılması, kullanıcının yazısında olmayan hataları varmış gibi göstermesine veya yanlış dil bilgisi kuralları üretmesine sebep olabilir. API anahtarlarının güvenli saklanmaması ve izinsiz veri gönderimi de gizlilik riski oluşturur.

### Amaç ve Hedefler

Kullanıcının yalnızca ders tükettiği değil, **yaptığı hatalara göre yönlendirildiği** bir mobil uygulama geliştirmek amaçlanmıştır:

- Dil becerilerini CEFR (A1–C2) seviyelerine göre **ayrı ayrı** değerlendirmek; seviye testi, yazma pratiği ve alıştırmalardan gelen verilerle zayıf konuları belirlemek.
- Yapay zekâ destekli yazma değerlendirmesinde hataları kontrol ederek ve doğrulanmış dil bilgisi anlatımları kullanarak **güvenilir geri bildirim** sunmak.
- **Aralıklı tekrar** yöntemiyle kelime ezberlemeyi kalıcı hâle getirmek.
- Günlük plan, haftalık özet, çalışma serisi ve rozetlerle düzenli çalışmayı desteklemek.
- Kullanıcı verilerini koruyan, modüler ve yeni beceriler eklenebilecek bir altyapı kurmak.

### Hedef Kitle

Günlük İngilizce, akademik İngilizce, iş İngilizcesi veya genel dil gelişimi amacıyla pratik yapmak isteyen üniversite öğrencileri, çalışanlar ve bireysel kullanıcılar.

## ✨ Özellikler

- 🧭 **Seviye Belirleme Testi:** A1'den C2'ye kademeli test, beceri bazında tahmini CEFR düzeyi ve öncelikli çalışma önerileri.
- ✍️ **Yapay Zekâ Destekli Yazma Asistanı:** Claude Haiku 5.5 ile 6 ölçüte göre 1–5 puanlama, sunucu tarafında doğrulanmış hatalar ve kısa Türkçe açıklamalar.
- 📚 **Grammar Coach:** En çok zorlanılan konuya göre doğrulanmış 18 konuluk anlatım havuzu ve çoktan seçmeli alıştırmalar.
- 🔁 **Kelime Tekrarı (SRS):** 1, 3, 7, 14 ve 30 günlük aralıklarla kelime kartları; öğrenme hedefine uygun yeni kelimeler.
- 📅 **Günlük Plan:** Ayrılan süreye göre kelime, dil bilgisi ve yazma görevlerini tek ekranda listeleme.
- 📈 **Haftalık İlerleme:** Haftalık hedef, aktivite göstergeleri, çalışma serisi ve rozetler.
- 🔒 **Gizlilik:** Varsayılan olarak kapalı yapay zekâ onayı, gizlilik politikası ve kullanıcının kendi verilerini silebilmesi.

## 🏗️ Sistem Mimarisi

LanguaSea **üç katmanlı istemci-sunucu mimarisi** ile geliştirilmiştir. Mobil uygulama doğrudan veritabanına veya yapay zekâ servisine bağlanmaz; bütün istekler FastAPI sunucusu üzerinden geçer. Bu yapı hem veri güvenliğini sağlar hem de iş mantığının tek merkezden yönetilmesini kolaylaştırır.

```mermaid
flowchart LR
    A["📱 Flutter Uygulaması<br/>(Riverpod + Repository)"] -->|"İstek + oturum belirteci (JWT)"| B["⚙️ FastAPI Sunucusu"]
    A -.->|"Giriş / Kayıt"| E["🔑 Supabase Auth"]
    B -->|"Kimlik doğrulama"| E
    B --> C[("🗄️ PostgreSQL<br/>Supabase – Frankfurt")]
    B -->|"Yazma değerlendirmesi<br/>(kullanıcı onayıyla)"| D["🤖 Claude Haiku 5.5"]
```

**Veri akışı:** Kullanıcı ekranda bir işlem yaptığında Flutter tarafındaki Riverpod yapısı ilgili Repository sınıfını çağırır. İstek, Supabase Auth üzerinden alınan oturum belirteciyle birlikte FastAPI sunucusuna gönderilir. Sunucu önce kullanıcının kimliğini doğrular, ardından gerekli işlemi (veritabanı kaydı, puanlama veya yapay zekâ değerlendirmesi) gerçekleştirip sonucu mobil uygulamaya döndürür.

## 🛠️ Kullanılan Teknolojiler

| Katman | Teknoloji | Kullanım Amacı |
|---|---|---|
| Mobil İstemci | Flutter ve Dart | Tek kod tabanıyla Android, iOS ve Web için arayüz geliştirme |
| Mimari ve Durum Yönetimi | Riverpod, MVVM, Repository Pattern | Arayüz, iş mantığı ve veri erişim katmanlarını ayırma |
| Sunucu (Backend) | Python ve FastAPI | API uç noktaları, veri doğrulama ve servis yönetimi |
| Veritabanı | PostgreSQL (Supabase – Frankfurt) | Kullanıcı profilleri, sorular, yazılar, kelimeler ve ilerleme kayıtları |
| Kimlik Doğrulama | Supabase Auth (JWT) | Kayıt, giriş ve yetkilendirme |
| Yapay Zekâ | Anthropic Claude Haiku 5.5 | Yazma görevlerinin ölçütlere göre değerlendirilmesi ve geri bildirim |
| Sürüm Kontrolü | Git ve GitHub | Ekip içi branch tabanlı çalışma ve değişiklik takibi |

### Veritabanı ve İçerik Havuzu

Veritabanı, gereksiz veri tekrarını önlemek amacıyla **16 tablodan** oluşacak şekilde tasarlanmıştır. Kullanıcı kimlikleri için ayrı tablo açılmamış, doğrudan Supabase Auth kimlikleri kullanılmıştır. Tüm tablolarda **satır düzeyinde güvenlik (RLS)** aktiftir.

Başlangıç veri havuzu:

| İçerik | Adet |
|---|---|
| Özgün okuma metni (6 seviye testi, 12 alıştırma) | 18 |
| Seviye testi sorusu (Grammar, Vocabulary, Reading; her seviyeden 3) | 54 |
| Dil bilgisi alıştırma sorusu | 54 |
| Okuma alıştırma sorusu | 36 |
| Doğrulanmış Türkçe dil bilgisi anlatımı | 18 |
| Yazma görevi | 12 |
| Kelime | 251 |

## 🧩 Uygulama Modülleri ve Çalışma Mantığı

### 1. Seviye Belirleme Sistemi

A1'den C2'ye kadar her seviye için 3 soru sorulur. Bir seviyeyi geçmek için **3 sorudan en az 2'sinin** doğru yanıtlanması gerekir. Sistem seviyeleri sırayla kontrol eder ve kullanıcının başarısız olduğu **ilk seviyede durur**; böylece alt seviyede eksiği olan bir kullanıcının üst seviyelerdeki soruları şansla bilerek yüksek seviye alması önlenir. "Bilmiyorum" seçeneği yanlış sayılır. Test sonunda öncelikli beceriler ve tahmini CEFR düzeyleri gösterilir.

### 2. Konu Ustalığı Takibi ve Dinamik Güncelleme

Yapay zekâ modelini sıfırdan eğitmek yerine kullanıcının performansını takip eden bir puanlama sistemi kurulmuştur. Her dil bilgisi konusundaki ustalık 0 ile 1 arasında tutulur ve başlangıçta **0.5** olarak atanır. Yeni bir sonuç geldiğinde puan şu formülle güncellenir:

```
M_yeni = (1 − α) · M_eski + α · r      (α = 0.2)
```

Burada **α = 0.2** öğrenme hızını, **r** ise sonucun doğru (1) veya yanlış (0) olmasını ifade eder. Tek bir yanlış cevap planı bozmaz, ancak tekrar eden hatalar konunun **zayıf** olarak işaretlenmesini sağlar. Bir konunun zayıf sayılması için en az **5 gözlem** gerekir.

Yazma seviyesi de dinamiktir: Kullanıcının mevcut seviyesinde yazdığı son 5 metnin ortalaması **4.0 ve üzerindeyse** seviye bir basamak yükselir, **2.0 ve altındaysa** bir basamak düşer.

### 3. Yapay Zekâ Destekli Yazma Asistanı

Kullanıcı serbest olarak veya bir göreve göre İngilizce metin yazar. Sunucu önce **günlük yazma limitini (günde 20 metin)** ve kelime sınırlarını kontrol eder; ardından metin, kullanıcının seviyesi ve zayıf konularıyla birlikte Claude Haiku 5.5'e gönderilir.

Metin şu **6 ölçüte** göre 1–5 arasında puanlanır: dil bilgisi, kelime seçimi, yazım/noktalama, cümle yapısı, akıcılık ve görevi tamamlama.

> **Uydurma hataya karşı önlem:** Modelin döndürdüğü her hatalı ifadenin kullanıcının metninde gerçekten geçip geçmediği sunucu tarafında kontrol edilir. Metinde bulunmayan ifadeler kullanıcıya gösterilmeden elenir. Model metni baştan yazmaz; yalnızca gerekli düzeltmeleri ve kısa Türkçe açıklamaları verir.

### 4. Grammar Coach

Kullanıcının en çok zorlandığı dil bilgisi konusunu öne çıkarır. Konu anlatımları yapay zekâya ürettirilmez; önceden hazırlanmış **18 konuluk doğrulanmış anlatım havuzundan** konu etiketiyle eşleştirilerek getirilir. Kullanıcı aynı ekranda kural özetini, örnek cümleleri ve sık yapılan hataları görür, ilgili çoktan seçmeli alıştırmaları çözer. Cevaplar sunucuda kontrol edilir ve konu ustalığını günceller.

### 5. Kelime Tekrarı (SRS)

Tekrar aralıkları **1, 3, 7, 14 ve 30 gün** olarak belirlenmiştir. Kullanıcı karttaki kelimeyi hatırlama durumuna göre seçim yapar:

| Seçim | Sonuç |
|---|---|
| **Kolay** | Sonraki aralığa geçilir |
| **Zorlandım** | Aynı aralıkta kalınır |
| **Hatırlamadım** | Tekrar süreci başa alınır |

Yeni kelimeler seçilirken kullanıcının profilindeki öğrenme hedefine (günlük, iş, akademik) uygun kelimelere öncelik verilir.

### 6. Günlük Plan ve Haftalık İlerleme Özeti

**Günlük plan** ekranı, kullanıcının ayırmak istediği süreye göre kelime tekrarı, dil bilgisi alıştırması ve yazma görevlerini tek ekranda listeler. Görevlerin tamamlanma durumu o gün yapılan gerçek işlemlerden otomatik hesaplanır.

**Haftalık ilerleme** ekranında haftalık çalışma hedefi (5 gün), Pazartesi–Pazar aktivite göstergeleri, güncel ve en uzun çalışma serisi ile kazanılan rozetler yer alır. Kullanıcıyı strese sokmamak için gün bitmeden seri sıfırlanmaz ve kazanılan rozetler geri alınmaz.

## 🎨 Arayüz Tasarımı

Görsel tasarımda **"Deep Sea Expedition" (Derin Deniz Keşfi)** teması benimsenmiştir. Koyu lacivert ve petrol mavisi tonları üzerine turkuaz vurgu rengi kullanılarak göz yormayan bir arayüz hedeflenmiştir. Başlıklarda **Bricolage Grotesque**, gövde metinlerinde **Figtree** yazı tipi kullanılmıştır.

| Kullanım | Renk Adı | Kod |
|---|---|---|
| Ana Arka Plan | Derin Okyanus Laciverti | `#071B26` |
| Kart Yüzeyi | Koyu Petrol Mavisi | `#102D3A` |
| İkincil Yüzey | Orta Deniz Mavisi | `#163B48` |
| Vurgu Rengi | Turkuaz | `#76D9D4` |
| Ana Metin | Açık Buz Beyazı | `#E8F5F4` |
| İkincil Metin | Açık Gri-Mavi | `#A4C4CA` |

**Geliştirilen ekranlar:** giriş/kayıt, profil oluşturma, seviye testi, kelime kartları, yazma asistanı, Grammar Coach, günlük plan ve haftalık özet. Tüm ekranlarda yükleniyor, boş veri ve hata durumları için ayrı arayüzler hazırlanmıştır. Yaklaşık **55 MB** boyutunda Android APK çıktısı alınmış ve gerçek telefonda test edilmiştir.

<!-- Ekran görüntüleri eklemek için: görselleri docs/screenshots/ klasörüne koyup aşağıdaki satırları açın.
<p align="center">
  <img src="docs/screenshots/seviye_testi.png" width="200">
  <img src="docs/screenshots/yazma_asistani.png" width="200">
  <img src="docs/screenshots/grammar_coach.png" width="200">
</p>
-->

## 🔐 Güvenlik ve Veri Gizliliği

- Sistemdeki **27 özel API uç noktasının tamamı** kimlik doğrulaması gerektirir (yalnızca sunucunun çalıştığını gösteren `/` sağlık kontrolü herkese açıktır). Kullanıcılar yalnızca kendi profillerine, test sonuçlarına ve yazı kayıtlarına erişebilir.
- API anahtarları ve veritabanı şifreleri **mobil uygulamaya gömülmemiştir**; yalnızca sunucudaki gizli yapılandırma dosyasında (`.env`) tutulur.
- KVKK ve GDPR gereklilikleri gözetilerek veritabanı **Avrupa Birliği bölgesinde (Frankfurt)** konumlandırılmıştır.
- Yazma değerlendirmesi için yapay zekâ kullanımı **varsayılan olarak kapalıdır**; kullanıcı açık onay vermeden hiçbir metin dış servise gönderilmez. Gönderilen metinlerle birlikte kullanıcının adı veya e-posta adresi paylaşılmaz.
- Profil ekranında gizlilik politikası ve kullanıcının kendi öğrenme verilerini silebilmesi için **onaylı veri silme** seçeneği bulunur. Ayrıntılar: [docs/GIZLILIK_POLITIKASI.md](docs/GIZLILIK_POLITIKASI.md)

## 🚀 Kurulum ve Çalıştırma

> Gerekenler: [Flutter SDK](https://docs.flutter.dev/get-started/install), Python 3.12, bir [Supabase](https://supabase.com) projesi ve bir Anthropic API anahtarı. Aşağıdaki komutlar Windows PowerShell içindir.

### 1. Depoyu klonlama

```powershell
git clone https://github.com/suaslan/LanguaSea.git
cd LanguaSea
```

### 2. Sunucuyu (Backend) kurma

```powershell
cd backend
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

`backend` klasöründe `.env` dosyası oluşturup veritabanı bağlantısı, Supabase adresi ve Anthropic API anahtarını girin. Ayarların tam listesi ve veritabanının (SQL dosyaları) nasıl kurulacağı [backend/README.md](backend/README.md) dosyasında anlatılmıştır.

> ⚠️ `.env` dosyası gizli bilgiler içerir ve GitHub'a **yüklenmez** (`.gitignore`).

Sunucuyu başlatma:

```powershell
fastapi dev app/main.py --reload-dir app --port 8001
```

Tarayıcıda `http://127.0.0.1:8001/docs` açılıyorsa sunucu hazırdır. Tüm uç noktaların örnek istek/cevapları: [docs/API_REHBERI.md](docs/API_REHBERI.md)

### 3. Mobil uygulamayı (Flutter) çalıştırma

Proje ana klasöründe `.env.example` dosyasını `.env` adıyla kopyalayıp `API_BASE_URL`, `SUPABASE_URL` ve `SUPABASE_PUBLISHABLE_KEY` değerlerini doldurun. (Android emülatöründe `API_BASE_URL=http://10.0.2.2:8001` kullanılır.)

```powershell
flutter pub get
flutter run
```

### 4. Android APK derleme (gerçek telefon için)

Sunucuyu `--host 0.0.0.0` ile başlatıp Windows güvenlik duvarında 8001 portuna izin verin. Ardından bilgisayarın Wi-Fi IP adresiyle derleyin:

```powershell
flutter build apk --release --dart-define=API_BASE_URL=http://BILGISAYAR_IP:8001
```

## ✅ Testler

Projenin farklı aşamalarında birim testleri, API güvenlik testleri, veritabanı denemeleri ve Flutter ekran/veri eşleştirme testleri uygulanmıştır.

| Test Türü | Sonuç | Durum |
|---|---|---|
| Sunucu (Backend) Testleri | 143 Başarılı / 0 Başarısız | ✅ |
| Flutter Uygulama Testleri | 94 Başarılı / 0 Başarısız | ✅ |
| Statik Kod Analizi | 0 Hata, 0 Uyarı | ✅ |
| Yetkilendirme Kontrolü | 27 / 27 Özel Uç Nokta Korumalı | ✅ |
| Veritabanı Güvenliği (RLS) | 16 / 16 Tabloda Aktif | ✅ |
| Fiziksel Cihaz Denemesi | Android APK (55 MB) Kurulumu | ✅ |

Testleri çalıştırma:

```powershell
# Sunucu testleri (backend klasöründe; gerçek veritabanı veya yapay zekâ gerekmez)
python -m pytest

# Flutter testleri ve statik analiz (proje ana klasöründe)
flutter test
flutter analyze
```

## 🧯 Karşılaşılan Sorunlar ve Çözümleri

| Sorun | Çözüm |
|---|---|
| **Veritabanı bağlantı sorunu:** Sunucu bölgesi ve bağlantı dizesindeki özel karakterler nedeniyle kimlik doğrulama hatası alındı. | Frankfurt bölgesinde yeni proje açıldı, bağlantı bilgileri ayrı değişkenlere bölündü. |
| **Saat farkı kaynaklı oturum hatası:** Bilgisayar ile sunucu saati arasındaki birkaç saniyelik fark yüzünden yeni oturum belirteçleri reddedildi. | Doğrulama aşamasına kısa bir saat toleransı eklendi. |
| **Ekip içi birleştirme ve uyum:** İstemci ve sunucu paralel geliştirildiği için birleştirmede veri formatı farkları çıktı. | Ekran kodlarını bozmadan Flutter veri katmanına bir çeviri (uyum) katmanı yazıldı. |
| **APK ağ izni:** Derlenen APK telefonda sunucuya bağlanamadı. | Android manifest dosyasına internet izni eklendi, sunucu adresi derleme sırasında verilebilir hâle getirildi. |

## 🔭 Sınırlılıklar ve Gelecek Çalışmalar

**Mevcut sınırlılıklar:**
- Listening ve Speaking laboratuvarları, sesli yapay zekâ konuşma pratiği ve anlık bildirim (push notification) sistemi henüz eklenmemiştir.
- Sunucu şu an yerel ağ üzerinden çalışmaktadır; gerçek yayın öncesinde HTTPS destekli bir bulut sunucuya taşınması ve gerçek kullanıcılarla pilot testler yapılması gerekmektedir.

**Gelecek çalışmalar:**
- Listening ve Speaking modüllerinin eklenmesi, ses tanıma ve seslendirme servislerinin bağlanması
- Bildirim altyapısının kurulması
- Uygulamanın HTTPS destekli bulut ortamında yayınlanması
- Farklı seviyelerdeki öğrencilerle kullanılabilirlik testleri

## 📂 Proje Klasör Yapısı

```
LanguaSea/
├── lib/              # Flutter uygulama kodu (ekranlar, Riverpod, Repository'ler)
├── test/             # Flutter testleri
├── assets/           # Yazı tipleri ve görseller
├── backend/
│   ├── app/          # FastAPI uygulaması (uç noktalar ve iş kuralları)
│   ├── sql/          # Veritabanı şeması ve başlangıç verileri
│   └── tests/        # Sunucu testleri
├── docs/             # API rehberi ve gizlilik politikası
├── android/ ios/ web/ windows/ linux/ macos/   # Platform dosyaları
└── pubspec.yaml      # Flutter bağımlılıkları
```

## 📚 Kaynakça

1. Council of Europe. *Common European Framework of Reference for Languages (CEFR).* https://www.coe.int/en/web/common-european-framework-reference-languages
2. Flutter Documentation. https://docs.flutter.dev/
3. Dart Documentation. https://dart.dev/guides
4. FastAPI Documentation. https://fastapi.tiangolo.com/
5. PostgreSQL Documentation. https://www.postgresql.org/docs/
6. Supabase Documentation. https://supabase.com/docs
7. Riverpod Documentation. https://riverpod.dev/
8. Anthropic API Documentation. https://docs.anthropic.com/
9. Git Documentation. https://git-scm.com/doc
10. Tono, Y. *The CEFR-J Wordlist Version 1.5.* Tokyo University of Foreign Studies. http://www.cefr-j.org/download.html (erişim: https://github.com/openlanguageprofiles/olp-en-cefrj)
11. Octanove Labs. *Octanove Vocabulary Profile C1/C2 Version 1.0.* CC BY-SA 4.0. https://github.com/openlanguageprofiles/olp-en-cefrj

> **İçerik kaynakları:** Genişletilmiş kelime havuzundaki (`backend/sql/seed_vocabulary_2.sql`) kelime seviyeleri A1–B2 için CEFR-J (10), C1–C2 için Octanove (11) listesinden alınmıştır. Octanove'dan türetilen C1–C2 bölümü aynı lisansla (CC BY-SA 4.0) paylaşılır. Türkçe anlamlar, örnek cümleler ve okuma metinleri proje için hazırlanmıştır.

---

<p align="center">
  <b>Sudenaz Akdaş</b> · <b>Elif Su Aslan</b><br>
  Danışman: Dilber Çetintaş<br>
  Malatya Turgut Özal Üniversitesi – Bilgisayar Mühendisliği · 2026
</p>

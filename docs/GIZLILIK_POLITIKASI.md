# LanguaSea Gizlilik Politikası ve Aydınlatma Metni (Taslak)

> Bu metin proje için hazırlanmış bir **taslaktır**; hukuki görüş değildir. Gerçek kullanıcı verisiyle
> yayına geçmeden önce güncel KVKK/GDPR hükümleri ve uzman görüşü ile gözden geçirilmelidir (README 10.2).
> Köşeli parantezli `[...]` alanlar yayın öncesinde doldurulmalıdır.

Son güncelleme: 10.12.2026

## 1. Hangi verileri işliyoruz?

| Veri | Ne için | Nerede tutulur |
|---|---|---|
| E-posta ve şifre | Hesap oluşturma ve giriş. Şifre tarafımızdan görülemez. | Supabase Auth |
| Profil: öğrenme hedefleri, günlük çalışma süresi, tercih edilen dil, öz değerlendirme seviyesi, yapay zekâ izni tercihi | Kişiselleştirilmiş plan ve içerik | PostgreSQL (Supabase) |
| Seviye testi cevapları (soru, seçilen şık, süre) ve beceri seviyeleri | Başlangıç seviyesini tahmin etmek | PostgreSQL |
| Yazdığın metinler, puanlar, hata listesi, yapay zekâ yorumu | Writing Assistant geri bildirimi ve gelişim paneli | PostgreSQL |
| Kelime listen ve tekrar geçmişin | Aralıklı tekrar planı | PostgreSQL |
| Grammar alıştırma cevapların ve konu ustalığın | Zayıf konuları belirlemek | PostgreSQL |
| Seri, haftalık hedef ve rozetler | **Saklanmaz**; yukarıdaki kayıtlardan her seferinde hesaplanır | — |

İşlemediğimiz veriler: ses kaydı ve mikrofon (Speaking modülü henüz yok), konum, rehber, reklam
kimliği, yaş ve doğum tarihi.

## 2. Yapay zekâya ne gönderiliyor?

Yazını değerlendirmek için **Anthropic'in Claude modeli** kullanılır (şu an Claude Haiku 5.5).

- **Yalnızca şu veriler gönderilir:** yazdığın metin, seçtiğin görevin yönergesi, tahmini seviyen,
  öğrenme hedeflerin ve zayıf konu adların.
- **Gönderilmeyenler:** e-posta, kullanıcı kimliği ve diğer profil bilgilerin.
- **Sadece iznin varsa:** Profilinden kalıcı yapay zekâ iznini açmadıysan metnin hiçbir zaman
  gönderilmez. İzin açık olsa bile **her gönderimde** ayrıca onay istenir. İznini istediğin zaman
  profilinden kapatabilirsin.
- Yapay zekâ servisine istek **uygulamadan değil, sunucumuzdan** yapılır; servis anahtarı uygulamada
  bulunmaz.
- Metinler bizim tarafımızda yapay zekâ modelini **eğitmek için kullanılmaz**.
- Anthropic'in verileri kendi tarafında nasıl işlediği ve sakladığı onların politikasına tabidir. Servis
  yurt dışında çalıştığı için veri **yurt dışına aktarılır**; yayın öncesinde sınır ötesi aktarım koşulları
  ayrıca değerlendirilmelidir (README 10.2).
- Yapay zekâ çıktıları hatalı olabilir. Geri bildirimler öğrenme desteğidir; **resmî sınav sonucu ya da
  sertifika değildir**. Seviyeler "tahmini CEFR düzeyi"dir.

## 3. Ne kadar süre saklıyoruz?

Şu an **otomatik silme süresi tanımlı değildir**; verilerin sen silene kadar saklanır. Yayın öncesinde bir
saklama süresi belirlenmelidir.

## 4. Verilerini nasıl silersin?

Profil ekranındaki **"Verilerimi sil"** ile bütün öğrenme verilerin kalıcı olarak silinir: profil, seviye testi
sonuçları, yazılar ve geri bildirimler, kelime listesi ve tekrar geçmişi, alıştırma cevapları ve konu
ustalıkları. **Bu işlem geri alınamaz.**

Giriş hesabın (e-posta) bu işlemle silinmez ve tekrar giriş yapabilirsin. Hesabın tamamen silinmesi için
`aslansuelif@gmail.com` adresine yaz.

## 5. Haklarının kullanımı

KVKK ve GDPR kapsamında verine erişme, düzeltme ve silme talep edebilirsin. Verilerinin büyük bölümünü
uygulamada zaten görürsün (gelişim paneli, yazı geçmişi, kelime listesi). Başvurular için:
`aslansuelif@gmail.com`.

## 6. Güvenlik

- İstemci ile sunucu arasındaki iletişim yayında HTTPS ile yapılmalıdır. *(Demo sürümünde yerel ağda http
  kullanılır; yayın öncesi kaldırılacaktır.)*
- Her istek giriş kimliğiyle doğrulanır; bir kullanıcı yalnızca kendi kayıtlarını görebilir.
- Gizli anahtarlar (yapay zekâ ve veritabanı) yalnızca sunucuda tutulur, uygulama paketinde bulunmaz.
- Yazı değerlendirmesi hata verirse sunucu günlüğüne yalnızca kısa bir hata özeti yazılır; yazının metni
  günlüğe yazılmaz.

## 7. Çocuklar

Uygulama yaş bilgisi toplamaz. 18 yaşından küçük kullanıcılar için yaşa uygun içerik ve ebeveyn izni
gereksinimleri ayrıca değerlendirilmelidir (README 2.3, 10.4).

## 8. Değişiklikler

Bu politika değiştiğinde yukarıdaki tarih güncellenir.

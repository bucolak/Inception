# Container Debian'ın dosyalarını ve programlarını kullanıyor, ama kendi kernel'i yok, hostun kernel'ini paylaşıyor.
FROM debian:bookworm

RUN apt-get update && apt-get install -y nginx openssl \
    && rm -rf /var/lib/apt/lists/*

# mkdir -p /etc/nginx/ssl -> Sertifika dosyalarının konacağı klasör (🔵 bizim seçtiğimiz yer)
# openssl req -> Sertifika oluşturma komutu
# -x509	-> Bir CA'ya gönderilecek bir istek yerine, kendi imzaladığımız hazır sertifika üret
# -nodes -> Gizli anahtarı şifreyle kilitleme. Kilitlersek nginx her açılışta şifre sorar ve açılamaz.
# -days 365	-> Sertifika 1 yıl geçerli
# -newkey rsa:2048 -> Yeni bir 2048 bitlik RSA anahtar çifti oluştur
# -keyout .../inception.key	-> Gizli anahtar dosyası
# -out .../inception.crt -> Sertifika dosyası
# -subj "/CN=bucolak.42.fr"	-> Sertifikanın kime ait olduğu (CN = alan adı). Bu bilgiyi verince openssl soru sormuyor.
# nginx conf'taki ssl_certificate ve ssl_certificate_key satırları bu iki dosyayı gösteriyor.
RUN mkdir -p /etc/nginx/ssl \
    && openssl req -x509 -nodes -days 365 \
    -newkey rsa:2048 \
    -keyout /etc/nginx/ssl/inception.key \
    -out /etc/nginx/ssl/inception.crt \
    -subj "/CN=bucolak.42.fr"

# Bu "Welcome to nginx!" sayfası. Bu dosya 80 portunu dinliyordu. 🟥 Subject sadece 443 istediği için sildik. Artık nginx sadece bizim 443'lü server bloğumuzu kullanıyor.
RUN rm -f /etc/nginx/sites-enabled/default

# Ana nginx.conf dosyası include conf.d/*.conf satırıyla bu dosyayı okuyor.
COPY conf/nginx.conf /etc/nginx/conf.d/inception.conf

EXPOSE 443

# -g "daemon off;" → nginx'e "ön planda kal" diyor. nginx varsayılan olarak kendini arka plana atıyor. O zaman PID 1 hemen biter ve container kapanır. 
# Bu ayar sayesinde nginx PID 1 olarak çalışmaya devam ediyor. PHP-FPM'deki -F ile aynı mantık.
# 🔵 Neden ENTRYPOINT değil de CMD? nginx'in bir script'e ihtiyacı yok, tek bir komut yeterli.
CMD ["nginx", "-g", "daemon off;"]

# apt-get ... nginx openssl ✅ Kendi sertifikamızı imzalamaya neden karar verdik:
# 🟥 Subject HTTPS istiyor (TLS 1.2/1.3). HTTPS için bir sertifika şart.
# Gerçek bir CA'dan sertifika almak için alan adının internette gerçekten var olması gerekiyor. bucolak.42.fr sadece hosts dosyamızda var, CA onu doğrulayamaz.
# Değerlendirme formu da "sertifikanın tanınmış olması gerekmez" diyor. Bu yüzden self-signed sertifika kullanıyoruz. openssl da sertifikayı üretmek için kullandığımız araç.
# -------------------------------------------------------
# CA (Certificate Authority) ne?
# Sertifika veren güvenilir kurum. Let's Encrypt, DigiCert gibi şirketler.
# Noter gibi çalışıyorlar: "Bu alan adı gerçekten bu kişiye ait" diye kontrol edip sertifikayı imzalıyorlar.
# Tarayıcıların içinde güvendikleri CA'ların bir listesi var (ca-certificates de container için bu listeyi kuruyordu). Bizim sertifikamızı bir CA değil, biz imzaladık. Tarayıcının uyarı vermesinin sebebi bu.
# -------------------------------------------------------
# RSA ne?
# Bir şifreleme yöntemi (adı onu bulan üç kişinin soyadlarının baş harflerinden geliyor). Birbirine bağlı iki anahtar üretiyor: biri gizli (private), biri herkese açık (public). Birinin kilitlediğini sadece diğeri açabiliyor. 2048 anahtarın uzunluğu, yani ne kadar güçlü olduğu.

#.key ile .crt arasındaki fark ne?

# Dosya	        İçinde ne var?	Kim görüyor?
# inception.key	Gizli anahtar	Sadece nginx
# inception.crt	Sertifika: açık anahtar + sahibi (CN=bucolak.42.fr) + geçerlilik tarihleri + imza	Herkes. nginx bunu her bağlantıda tarayıcıya gönderiyor.

#Bir benzetme: .crt herkese gösterdiğin kimlik kartı. .key ise o kartın gerçekten sana ait olduğunu kanıtlayan ve sadece sende olan imza. Tarayıcı kartı görüyor, sunucu da gizli anahtarıyla "bu kart benim" diye kanıtlıyor. Ondan sonra şifreli bağlantı kuruluyor.
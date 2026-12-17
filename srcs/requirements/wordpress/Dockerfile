# Container Debian'ın dosyalarını ve programlarını kullanıyor, ama kendi kernel'i yok, hostun kernel'ini paylaşıyor.
FROM debian:bookworm
    
    # "update debian'da paket katalogunu yeniler, install PHP-FPM ve WordPress'in ihtiyaç duyduğu paketleri kurar."
RUN apt-get update && apt-get install -y \
    # PHP-FPM servisi, PHP’yi çalıştıran motor. Asıl paket bu.
    php8.2-fpm \
    # PHP’nin MariaDB’ye bağlanmasını sağlar (mysqli).
    php8.2-mysql \
    # WordPress’in internete istek atması için (güncellemeler, eklentiler).
    php8.2-curl \
    # Resim işleme (yüklenen resimlerin küçültülmesi gibi).
    php8.2-gd \
    # XML okuma (RSS, bazı eklentiler).
    php8.2-xml \
    # Çok baytlı karakterler, yani Türkçe karakterler gibi ASCII dışı metinler.
    php8.2-mbstring \
    # Eklenti ve tema yüklerken zip dosyalarını açmak için.
    php8.2-zip \
    # Dil ve bölge ayarları (tarih, sayı biçimleri).
    php8.2-intl \
    # Komut satırından dosya indirmek için program. WordPress’i ve WP-CLI’ı indirmekte kullanıyoruz.
    curl \
    # HTTPS sitelerinin sertifikalarını doğrulamak için güvenilir kök sertifikalar. Bu paket olmadan curl https://... “sertifika doğrulanamadı” hatası verir.
    ca-certificates \
    # mariadb-admin ping ile MariaDB’yi beklemek için.
    mariadb-client \
    # İndirilen paket listesini siliyor, kurulumdan sonra işe yaramıyor. Image küçülsün diye aynı RUN satırında yapılıyor.
    && rm -rf /var/lib/apt/lists/* \
    # mkdir -p /var/www/html: WordPress dosyalarının konacağı dizin. -p dizin zaten varsa hata vermez.
    && mkdir -p /var/www/html \
    # curl -fsSL: dört seçenek bir arada:
       # -f: sunucu hata döndürürse (404 gibi) başarısız say, hata sayfasını dosya diye indirme
       # -s: ilerleme çubuğunu gösterme (silent)
       # -S: ama hata olursa mesajı göster
       # -L: yönlendirmeleri takip et
       # | (pipe): curl’ün indirdiği veriyi diske yazmadan doğrudan tar’a aktarır.
       # tar -xz: arşivi aç (x = extract), gzip ile sıkıştırılmış (z). "sıkıştırmayı çözerek aç".
       # --strip-components=1: Arşivin içinde her şey bir wordpress/ klasörünün içinde. Bu seçenek o en üstteki klasörü atlar. Böylece dosyalar /var/www/html/wordpress/... yerine doğrudan /var/www/html/... altına açılır.
       # -C /var/www/html: dosyaları bu dizine aç.
    && curl -fsSL https://wordpress.org/latest.tar.gz \
    | tar -xz --strip-components=1 -C /var/www/html

# WP-CLI kurulumu yapıyo, ve çalışma izni veriyo.
RUN curl -fsSL -o /usr/local/bin/wp https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar \
    && chmod +x /usr/local/bin/wp

# Bu bizim confg dosyamızı PHP-FPM'in config dosyasının yerine koyar.
COPY conf/www.conf /etc/php/8.2/fpm/pool.d/www.conf

# PHP_FPM PID'yi yazacağı klasör. Bu olmazsa PHP-FPM çalışamaz.
RUN mkdir -p /run/php

# Burda entrypoint.sh dosyamızı containerın içine kopyalıyoruz. Bu yol şart değil, bizim tercihimiz. /usr/local/bin sonradan eklenen programların klasik yeri. Başka bir yol da seçebilirdin, yeter ki ENTRYPOINT satırında aynı yolu yaz.
COPY tools/entrypoint.sh /usr/local/bin/entrypoint.sh

# ENTRYPOINT ["/usr/local/bin/entrypoint.sh"] dosyayı doğrudan program olarak çalıştırıyor. 
# Linux bir dosyayı program gibi çalıştırmak için onda çalıştırma izni (x) arıyor. İzin yoksa container açılırken "permission denied" verir.
# (ENTRYPOINT ["sh", "dosya"] şeklinde yazsaydık gerekmezdi, çünkü o zaman dosyayı sh okurdu.)
RUN chmod +x /usr/local/bin/entrypoint.sh

EXPOSE 9000

# entrypoint.sh dosyamızın yolunu veriyoruz, docker containerı ayağa kaldırırken bunu çalıştırıcak.
# Köşeli parantezli yazım (exec form) sayesinde script PID 1 olarak başlıyor.
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]

# WP-CLI ne?
# WordPress'i komut satırından yöneten araç. Normalde WordPress'i kurmak için tarayıcıda bir kurulum sihirbazından geçiyorsun: dil seç, veritabanı bilgilerini gir, admin hesabını oluştur. WP-CLI bunları komutla yapıyor. Entrypoint'te kullandığımız komutlar:

# wp config create → wp-config.php dosyasını oluşturuyor
# wp core is-installed → "WordPress kurulu mu?" diye kontrol ediyor
# wp core install → siteyi ve admin hesabını kuruyor
# wp user create → ikinci kullanıcıyı (writer) ekliyor

# Kurulum tamamen otomatik olduğu için değerlendiren kişi siteyi açınca kurulum sayfasını görmüyor. Formda bu açıkça isteniyor: "Kurulum sayfasını görmemelisiniz".
# -------------------------------------------------------- 
# ca-certificates'i neden kurduk?
# Bizim nginx sertifikamız için değil. Build sırasında curl iki dosya indiriyor: WordPress'i https://wordpress.org'dan, WP-CLI'ı https://raw.githubusercontent.com'dan.
# Bu sitelerin sertifikaları gerçek CA'lar tarafından imzalanmış. curl onları kontrol etmek için CA listesine ihtiyaç duyuyor.
# Paket olmasa curl "sertifika doğrulanamadı" der ve build durur.
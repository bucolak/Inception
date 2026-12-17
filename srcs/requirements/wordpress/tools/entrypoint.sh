#!/bin/sh
# "Bu dosyayı sh ile çalıştır.". Yani komutları çalıştır.

# "Herhangi bir komut hata verirse script'i orada durdur." Bir adım başarısız olursa script devam edip yarım bir kurulum bırakmasın diye.
set -e

MYSQL_PASSWORD=$(cat /run/secrets/db_password)
. /run/secrets/credentials

# depends_on sadece MariaDB container'ının başlamasını bekliyor, hazır olmasını beklemiyor. Bu blok MariaDB gerçekten cevap verene kadar bekliyor.
# until ...; do ... done	"... başarılı olana kadar döngüyü tekrarla"
# >/dev/null 2>&1	Komutun çıktısını ve hata mesajlarını çöpe at, ekrana basma. /dev/null = Linux'un çöp kutusu, 2>&1 = hataları da aynı yere gönder.
# Bu aslında hataları görmemizi engelliyor ama MariaDB açılırken ilk birkaç ping zaten başarısız olacak. Bunun için yapıyoruz.
# mariadb-admin -h mariadb ping	MariaDB'ye "ayakta mısın?" diye soruyor. -h = host. Değer .env'den geliyor: mariadb.
# i=$((i + 1))	Sayacı 1 artır
# [ "$i" -ge 30 ]	"Sayaç 30'a ulaştı mı?" (-ge = büyük veya eşit)
# echo ... >&2	Hata mesajını yaz (>&2 = hata çıktısına yaz, docker logs'ta görünüyor)
# exit 1	Script'i hatayla bitir. Container kapanır, restart politikası onu yeniden başlatır.
# sleep 1	Bir sonraki denemeden önce 1 saniye bekle
i=0 # burda bi deneme sayacı başlatıyoruz.
until mariadb-admin -h "${WORDPRESS_DB_HOST}" ping >/dev/null 2>&1; do
    i=$((i + 1))
    if [ "$i" -ge 30 ]; then
        echo "MariaDB is not reachable after 30 attempts" >&2
        exit 1
    fi
    sleep 1
done

# 2) Create wp-config.php if missing
# [ ! -f dosya ] → "Bu dosya yoksa" (-f = dosya var mı, ! = değil).
# wp config create → WordPress'in veritabanı bağlantı bilgilerini içeren wp-config.php dosyasını, .env'deki değerlerle oluşturuyor.
# --path=/var/www/html → WordPress'in bulunduğu klasör.
# --allow-root → WP-CLI root olarak çalıştırılınca uyarı verip duruyor. Bu seçenek "root olduğumu biliyorum, devam et" demek. Entrypoint root olarak çalıştığı için gerekli.
# --dbname -> Hangi veritabanı
# --dbuser -> Hangi kullanıcıyla bağlanılacak
# --dbpass -> O kullanıcının şifresi
# --dbhost -> Veritabanı hangi makinede
if [ ! -f "/var/www/html/wp-config.php" ]; then
    wp config create \
        --path=/var/www/html \
        --dbname="${MYSQL_DATABASE}" \
        --dbuser="${MYSQL_USER}" \
        --dbpass="${MYSQL_PASSWORD}" \
        --dbhost="${WORDPRESS_DB_HOST}" \
        --allow-root
fi

# 3) Install WordPress if not installed
# wp core is-installed → "WordPress kurulu mu?" diye kontrol ediyor. Ekrana bir şey yazmıyor, sadece başarılı ya da başarısız sonuç dönüyor. ! ile "kurulu değilse" oluyor.
# --path=/var/www/html -> WordPress dosyalarının bulunduğu klasör. Her wp komutu ayrı bir program çalıştırması olduğu için her komutta tekrar yazılıyor.
# --allow-root	Script root olarak çalışıyor. WP-CLI root görünce durduğu için "biliyorum, devam et" diyoruz.
# wp core install \	-> Kurulumu yap: veritabanında WordPress tablolarını oluştur, site ayarlarını ve admin hesabını kaydet. Satır sonundaki \ komutun alt satırda devam ettiğini gösteriyor.
# --title="${WP_TITLE}"	-> Sitenin başlığı → Inception. Tarayıcı sekmesinde ve sayfanın üstünde görünüyor.
# --admin_user="${WP_ADMIN_USER}" -> Yönetici kullanıcı adı → bucolak. 🟥 İçinde "admin" geçemez.
# --admin_password="${WP_ADMIN_PASSWORD}" -> Yöneticinin şifresi.
# --admin_email="${WP_ADMIN_EMAIL}"	-> Yöneticinin e-postası. WordPress bu alanı zorunlu tutuyor.
# --skip-email -> Kurulum bitince "siteniz hazır" e-postası gönderme. Container'da e-posta sunucusu yok.
# wp user create "${WP_USER}" "${WP_USER_EMAIL}" \	İkinci kullanıcıyı oluştur.
#    İlk iki değerin önünde -- yok, sırayla yazılıyorlar: önce kullanıcı adı (writer), sonra e-posta. 🟥 Subject iki kullanıcı istiyor.
# --user_pass="${WP_USER_PASSWORD}"	-> İkinci kullanıcının şifresi
# --role=author	-> Kullanıcının rolü. author kendi yazılarını yazıp yayınlayabiliyor ve yorum yapabiliyor, ama site ayarlarına dokunamıyor. Yani yönetici değil.
if ! wp core is-installed --path=/var/www/html --allow-root; then
    wp core install \
        --path=/var/www/html \
        --url="https://${DOMAIN_NAME}" \
        --title="${WP_TITLE}" \
        --admin_user="${WP_ADMIN_USER}" \
        --admin_password="${WP_ADMIN_PASSWORD}" \
        --admin_email="${WP_ADMIN_EMAIL}" \
        --skip-email \
        --allow-root

    wp user create "${WP_USER}" "${WP_USER_EMAIL}" \
        --path=/var/www/html \
        --user_pass="${WP_USER_PASSWORD}" \
        --role=author \
        --allow-root
fi

# Give file ownership to the PHP-FPM worker user
# WordPress dosyalarını root oluşturdu. PHP-FPM worker'ları ise www-data olarak çalışıyor. Bu satır dosyaların sahibini www-data yapıyor. Böylece WordPress resim yükleyebiliyor ve eklenti kurabiliyor. -R = alt klasörlerle birlikte.
chown -R www-data:www-data /var/www/html

# 4) Start PHP-FPM as PID 1
# -F → ön planda kal (foreground). Varsayılanda PHP-FPM kendini arka plana atıyor.
# exec → script'in yerine PHP-FPM'i koyuyor. Script yok oluyor ve PHP-FPM PID 1 oluyor. exec olmasaydı PID 1 script olarak kalırdı ve docker stop'un gönderdiği kapanma sinyali PHP-FPM'e ulaşmazdı.
exec php-fpm8.2 -F


# WordPress'i Dockerfile'da kurmadık mı?
#Dockerfile'da sadece WordPress'in dosyalarını indirdik, yani programın kodunu. Bir uygulamanın kurulum dosyalarını bilgisayara indirmek gibi.
# Kurulum ise başka bir iş: veritabanında tabloları oluşturmak, site adresini ve başlığını kaydetmek, admin hesabını açmak. wp core install bunu yapıyor.

# Bu işi Dockerfile'da yapamazdık, çünkü build sırasında MariaDB çalışmıyor ve kurulum bilgileri veritabanına yazılıyor. Bu adım olmasa siteyi açınca kurulum sihirbazı çıkardı. Değerlendirme formunda bu açıkça yasak.

# --path neden her komutta tekrar yazılıyor?
# Her wp komutu ayrı bir program çalıştırması. Bir önceki komutta ne yazdığını hatırlamıyor. 
# if satırındaki wp core is-installed bir çalıştırma, wp core install başka bir çalıştırma. Her biri WordPress'in nerede olduğunu kendisi bilmek zorunda.


# --url neden önemli?
#WordPress sayfalardaki linkleri bu adresle oluşturuyor. Örneğin:

#CSS dosyası: https://bucolak.42.fr/wp-content/themes/.../style.css
#Giriş yaptıktan sonra yönlendirme: https://bucolak.42.fr/wp-admin/

# Adres yanlış olsaydı, mesela http://localhost, tarayıcı yanlış adrese gönderilirdi ve sayfanın stilleri yüklenmezdi. WordPress bu adresi veritabanına kaydediyor.
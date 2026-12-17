#!/bin/sh
set -e

MYSQL_PASSWORD=$(cat /run/secrets/db_password)
MYSQL_ROOT_PASSWORD=$(cat /run/secrets/db_root_password)

# 1) Sistem tabloları yoksa hazırla
# [ ! -d klasör ]" -> Bu klasör yoksa" (-d = klasör var mı). WordPress script'indeki -f dosya içindi, bu klasör için.
# /var/lib/mysql/mysql -> MariaDB'nin kendi sistem veritabanı: kullanıcı hesapları, yetkiler gibi bilgiler burada. Bizim wordpress veritabanımızla ilgisi yok. Bu klasör yoksa volume boş demek.
# mariadb-install-db -> MariaDB'nin çalışması için gereken sistem tablolarını oluşturuyor. Boş bir deftere sayfa numaralarını basmak gibi.
# --user=mysql -> Oluşan dosyaların sahibi mysql olsun, sunucu da mysql olarak çalışacak.
# --datadir=/var/lib/mysql-> Veriler bu klasöre, yani volume'a yazılsın.
if [ ! -d "/var/lib/mysql/mysql" ]; then
    mariadb-install-db --user=mysql --datadir=/var/lib/mysql
fi

# 2) İlk açılış: veritabanını ve kullanıcıları oluştur
# MariaDB her veritabanı için ayrı bir klasör açıyor. /var/lib/mysql/wordpress klasörü yoksa veritabanımız henüz oluşturulmamış, yani bu ilk açılış. Varsa bu blok atlanıyor ve veri korunuyor.
# <<EOF ile EOF arasındaki satırları /tmp/init.sql dosyasına yazıyor (heredoc). ${...} değişkenleri yazılmadan önce .env'deki değerlerle değiştiriliyor.
# CREATE DATABASE IF NOT EXISTS wordpress;	wordpress adında bir veritabanı oluştur (zaten yoksa).
# CREATE USER IF NOT EXISTS 'buket'@'%' IDENTIFIED BY '...';	buket kullanıcısını şifresiyle oluştur. @'%' = "her adresten bağlanabilir". WordPress başka bir container'dan, yani başka bir IP'den bağlandığı için gerekli. @'localhost' yazsaydık sadece mariadb container'ının içinden bağlanılabilirdi.
# GRANT ALL PRIVILEGES ON wordpress.* TO 'buket'@'%';	buket'e sadece wordpress veritabanında (.* = içindeki bütün tablolar) tam yetki ver. Başka veritabanlarına dokunamaz.
# 
# FLUSH PRIVILEGES;	Yetki tablolarını yeniden yükle, değişiklikler hemen geçerli olsun.
# exec	Script'in yerine MariaDB'yi koy → MariaDB PID 1 oluyor.
# mariadbd	MariaDB sunucu programı
# --user=mysql	Root olarak değil, mysql kullanıcısı olarak çalış.
# --console	Logları ekrana yaz → docker logs mariadb ile görünüyor.
# --init-file=/tmp/init.sql	Açılırken önce bu dosyadaki SQL'leri çalıştır, sonra normal şekilde bağlantı bekle.
if [ ! -d "/var/lib/mysql/${MYSQL_DATABASE}" ]; then
    cat > /tmp/init.sql <<EOF
CREATE DATABASE IF NOT EXISTS ${MYSQL_DATABASE};
CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${MYSQL_PASSWORD}';
GRANT ALL PRIVILEGES ON ${MYSQL_DATABASE}.* TO '${MYSQL_USER}'@'%';
ALTER USER 'root'@'localhost' IDENTIFIED BY '${MYSQL_ROOT_PASSWORD}';
FLUSH PRIVILEGES;
EOF
    exec mariadbd --user=mysql --console --init-file=/tmp/init.sql
fi

# 3) Sonraki açılışlar: sadece sunucuyu başlat
# Veritabanı zaten var, kurulum gerekmiyor. MariaDB doğrudan PID 1 olarak başlıyor.
exec mariadbd --user=mysql --console


# --user=mysql kararını kim verdi?
  # Daha önce konuştuğumuz konu: MariaDB root olarak çalışmak istemiyor. Debian kurulumda mysql kullanıcısını açıyor, biz de bu yüzden --user=mysql yazıyoruz.

# /var/lib/mysql, MariaDB'nin veri klasörü. WordPress'teki /var/www/html gibi düşünebilirsin, doğru benzetme yapmışsın. İçinde her veritabanı için bir alt klasör var:
# /var/lib/mysql/          ← MariaDB'nin veri dolabı (volume buraya bağlı)
#    ├── mysql/            ← MariaDB'nin kendi çekmecesi (kullanıcılar, yetkiler)
#    └── wordpress/        ← bizim çekmecemiz (yazılar, sayfalar, site kullanıcıları)

# Root şifresi meselesi
  # MariaDB'nin içinde kendi yönetici hesabı var ve adı root. Linux'taki root ile ilgisi yok, sadece adları aynı.
  # Debian'da bu hesap varsayılan olarak şifresiz. 🔵 Biz güvenlik için .env'deki MYSQL_ROOT_PASSWORD değeriyle ona bir şifre koyuyoruz.
  # Değerlendirme formunda "veritabanına nasıl giriş yapılır açıkla" maddesi var. Orada docker exec -it mariadb mariadb -u root -p yazıp bu şifreyi gireceksin.

# mariadbd ne?
  # MariaDB'nin kendisi. apt-get install mariadb-server komutu bu programı kuruyor. Sondaki d harfi "daemon" demek, yani arka planda sürekli çalışan servis programı. (sshd de aynı mantıkla adlandırılmış.)

# init.sql nerede? Değerlendirmede göstermem gerekir mi?
  # Script ilk açılışta onu container'ın içinde, /tmp klasörüne yazıyor. Repoda yok. Göstermen gerekmiyor. Sorulursa "ilk açılışta script SQL komutlarını bu dosyaya yazıyor, MariaDB de açılırken dosyayı okuyup çalıştırıyor" demen yeterli.

# --console ne?
  # Logları bir dosyaya değil ekrana yazdırıyor. docker logs mariadb komutunun MariaDB'nin mesajlarını gösterebilmesi bunun sayesinde.
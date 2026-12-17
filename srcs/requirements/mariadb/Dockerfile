# Container Debian'ın dosyalarını ve programlarını kullanıyor, ama kendi kernel'i yok, hostun kernel'ini paylaşıyor.
FROM debian:bookworm
# debian'ın paket listesini yenileyip mariadb sunucusnu indiriyo, sonra paket listesini siliyo.
# mkdir -p /run/mysqld -> mariadb'nin socket dosyasının açılacağı klasörü oluşturuyor. Socket dosyasını (ve PID dosyasını) MariaDB açılırken kendisi oluşturuyor.
# chown mysql:mysql /run/mysqld -> Klasörün sahibini mysql kullanıcısı yapıyor. MariaDB --user=mysql ile, yani root olarak değil mysql kullanıcısıyla çalışıyor. Klasörün sahibi root olsaydı içine socket'i yazamaz ve açılamazdı.
# MariaDB güvenlik için root olarak çalıştırılmamayı istiyor. Root olarak başlatmaya çalışırsan, ayrıca izin vermediğin sürece çalışmayı reddediyor. Mantığı şu: biri veritabanını ele geçirirse root yetkisine sahip olmasın.
# Bu yüzden entrypoint'te mariadbd --user=mysql yazdık. Klasörü de chown ile o kullanıcıya verdik.
RUN apt-get update && apt-get install -y mariadb-server \
    && rm -rf /var/lib/apt/lists/* && mkdir -p /run/mysqld \
    && chown mysql:mysql /run/mysqld

COPY tools/entrypoint.sh /usr/local/bin/entrypoint.sh    

# Ana dosya mariadb.cnf bu klasörü !includedir ile okuyor. Adı 70 ile başladığı için 50-server.cnf'ten sonra okunuyor ve onun bind-address = 127.0.0.1 ayarını 0.0.0.0 ile eziyor. Böylece WordPress başka bir container'dan bağlanabiliyor.
COPY conf/70-mariadb-config.cnf /etc/mysql/mariadb.conf.d/70-mariadb-config.cnf

RUN chmod +x /usr/local/bin/entrypoint.sh

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]

EXPOSE 3306
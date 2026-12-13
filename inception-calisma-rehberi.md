# Inception Öncesi Çalışma Rehberi
### Docker · Docker Compose · MariaDB · WordPress
*42 Istanbul — Inception projesi için kıdemli bakış açısıyla hazırlanmış soru-cevap rehberi*

---

## Nasıl kullanılır

Bu rehber üç ana bölümden oluşuyor: **Docker**, **MariaDB**, **WordPress**. Her bölümün başında o konuyla ilgili **soru listesi** var, hemen altında da **cevaplar**. En sonda dördüncü bölümde üçünün birbiriyle nasıl ilişki kurduğunu ve bunun Inception'da ne işe yaradığını anlattım.

Öğrenme sırası önerim: önce Docker'ı sindir (projenin %70'i bu), sonra MariaDB ve WordPress'i "Docker içinde çalışan servisler" olarak düşün, en son da 4. bölümle hepsini birleştir.

---
---

# BÖLÜM 1 — DOCKER

## Soru Listesi

1. Docker nedir, hangi problemi çözer?
2. Container (konteyner) nedir? Sanal makineden (VM) farkı ne?
3. Image (imaj) nedir? Container ile ilişkisi ne?
4. Dockerfile nedir? Ne işe yarar?
5. Docker "layer" (katman) mantığı nedir? Neden önemli?
6. Docker Hub / registry nedir?
7. `docker build`, `docker run`, `docker ps`, `docker exec` gibi temel komutlar ne yapar?
8. ENTRYPOINT ve CMD nedir? Aralarındaki fark ne?
9. PID 1 ve "daemon" meselesi nedir? (Inception'da neden önemli?)
10. Volume (birim) nedir? Veri neden container içinde tutulmaz?
11. Docker network (ağ) nedir? Container'lar birbirini nasıl bulur?
12. Port mapping (port eşleme) nedir?
13. Environment variable ve `.env` dosyası nedir?
14. Docker "secret" nedir?
15. Restart policy nedir?
16. Docker Compose nedir? `docker` ile farkı ne?
17. `docker-compose.yml` nedir? İçinde ne bulunur?
18. YAML nedir? Neden bu formatlar kullanılıyor?
19. `.conf` gibi konfigürasyon dosyaları nedir? (nginx.conf, my.cnf vb.)

## Cevaplar

### 1. Docker nedir, hangi problemi çözer?

Docker, uygulamaları **container** denen izole, taşınabilir paketler içinde çalıştırmanı sağlayan bir platformdur. Çözdüğü klasik problem: **"benim makinemde çalışıyordu ama sunucuda çalışmadı."**

Bir uygulama tek başına çalışmaz; belirli bir işletim sistemi, belirli kütüphane sürümleri, belirli ayarlar ister. Docker, uygulamayı *ihtiyaç duyduğu her şeyle birlikte* tek bir pakete koyar. Böylece o paket senin bilgisayarında da, arkadaşının bilgisayarında da, sunucuda da **aynı** şekilde çalışır.

Kısaca: bağımlılık cehennemini bitirir, ortamlar arası tutarlılık sağlar ve servisleri birbirinden izole eder.

### 2. Container nedir? VM'den farkı ne?

**Container**, işletim sisteminin çekirdeğini (kernel) host makineyle paylaşan, ama dosya sistemi/süreçleri/ağı izole edilmiş hafif bir çalışma ortamıdır.

Fark şurada:
- **VM (Sanal Makine):** İçinde tam bir işletim sistemi çalıştırır (kendi kernel'i dahil). Ağır, yavaş açılır, çok yer kaplar.
- **Container:** Kendi kernel'ini taşımaz, host'unkini kullanır. Sadece uygulamayı ve bağımlılıklarını taşır. Hafif, saniyeler içinde açılır, az yer kaplar.

Benzetme: VM = her daireye ayrı bina dikmek. Container = tek binada birbirinden bağımsız daireler. Bina (kernel) ortak, ama daireler (container) izole.
ou
> **Inception notu:** Projeyi genelde bir VM'in *içinde* çalıştırırsın, ama o VM'in içinde her servis ayrı bir *container*'dır. Yani iki katman: dıştaki VM, içindeki container'lar.

### 3. Image nedir? Container ile ilişkisi ne?

**Image (imaj)**, bir container'ın "kalıbı"dır — salt okunur bir şablon. İçinde dosya sistemi, kütüphaneler, uygulama ve çalıştırma talimatları vardır.

**Container**, bu imajın çalışan hâlidir.

İlişki: **Image = tarif, Container = pişmiş yemek.** Aynı imajdan (tarif) istediğin kadar container (yemek) üretebilirsin. Sınıf–nesne (class–object) ilişkisine de benzetebilirsin: imaj sınıf, container o sınıftan üretilmiş bir örnektir.

### 4. Dockerfile nedir?

**Dockerfile**, bir imajı nasıl inşa edeceğini adım adım anlatan metin dosyasıdır. `docker build` bu dosyayı okuyup imajı üretir.

İçinde tipik komutlar:
- `FROM` → hangi temel imajdan başlıyorsun (örn. `FROM debian:bullseye`)
- `RUN` → build sırasında çalışacak komutlar (paket kurma vb.)
- `COPY` → host'tan imaja dosya kopyalama
- `EXPOSE` → hangi portu kullanacağını belgeler
- `ENTRYPOINT` / `CMD` → container ayağa kalkınca ne çalışacak

> **Inception notu:** Projede hazır imaj çekmen (nginx, mariadb gibi) **yasak**. Sadece bir temel imajdan (`alpine` veya `debian`, üstelik en son değil *bir önceki* stabil sürüm) başlayıp her servisin Dockerfile'ını **kendin** yazacaksın. Bu, "imaj nasıl yapılır"ı öğretmenin projedeki asıl amacı.

### 5. Layer (katman) mantığı nedir?

Dockerfile'daki **her komut bir katman** üretir. İmaj, üst üste binmiş bu katmanlardan oluşur. Docker bu katmanları **önbelleğe alır (cache)**.

Neden önemli:
- Bir katmanı değiştirmezsen, tekrar build'de Docker onu yeniden çalıştırmaz, cache'ten alır → build hızlanır.
- Bu yüzden **az değişen şeyleri üste, sık değişen şeyleri alta** yazmak iyi bir pratiktir. Örn. paket kurulumunu üste koy, kendi config dosyanı en alta; böylece config'i değiştirdiğinde paketler yeniden kurulmaz.

### 6. Docker Hub / registry nedir?

**Registry**, imajların depolandığı/paylaşıldığı bir depodur. **Docker Hub**, Docker'ın resmî ve en yaygın registry'sidir. `docker pull nginx` dediğinde imaj oradan iner.

> **Inception notu:** Hazır uygulama imajlarını Docker Hub'dan çekmek yasak — ama *temel* imajı (`debian`, `alpine`) oradan almak serbest, çünkü onlar senin üstüne inşa edeceğin boş temel.

### 7. Temel komutlar ne yapar?

- `docker build -t isim .` → mevcut klasördeki Dockerfile'dan `isim` etiketli imaj üretir.
- `docker run imaj` → imajdan bir container başlatır.
- `docker ps` → çalışan container'ları listeler (`-a` ile durmuş olanları da).
- `docker exec -it container bash` → çalışan container'ın içine girip komut çalıştırır (debug için altın değerinde).
- `docker logs container` → container'ın çıktısını gösterir (hata ayıklamanın ilk durağı).
- `docker images` → yerel imajları listeler.
- `docker rm` / `docker rmi` → container / imaj siler.

### 8. ENTRYPOINT ve CMD nedir? Fark ne?

İkisi de "container ayağa kalkınca ne çalışsın"ı belirler ama davranışları farklı:
- **ENTRYPOINT:** Container'ın *asıl* çalıştırılabilir komutu. Genelde sabittir.
- **CMD:** ENTRYPOINT'e verilecek *varsayılan argümanlar* ya da (ENTRYPOINT yoksa) tek başına çalışacak komut. `docker run` sırasında dışarıdan kolayca değiştirilebilir.

Yaygın kalıp: `ENTRYPOINT ["baslat.sh"]` + `CMD ["--varsayilan"]`. Böylece script hep çalışır, argüman esnek kalır.

### 9. PID 1 ve "daemon" meselesi (Inception'da kritik!)

Container içinde ilk başlatılan süreç **PID 1** olur. Container, bu PID 1 süreci yaşadığı sürece ayakta kalır; o ölürse container durur.

Inception'ın önemli bir kuralı: servisi **hacky yöntemlerle** ayakta tutmak **yasak**. Yani:
- `tail -f /dev/null`, `sleep infinity`, `while true`, `bash` gibi numaralarla container'ı ayakta tutmak → **yanlış**.
- Doğrusu: asıl servisi **foreground'da (ön planda) daemon olarak** PID 1 yapmak.
  - NGINX → `nginx -g "daemon off;"`
  - PHP-FPM → `php-fpm7.4 -F` (veya `--nodaemonize`)
  - MariaDB → `mysqld` / `mysqld_safe` uygun bayraklarla

Mantık: container **tek bir uzun ömürlü süreç** çalıştırmalı, o da senin asıl servisin olmalı. Bu, "container = tek sorumluluk" felsefesinin de gereği.

### 10. Volume nedir? Veri neden container içinde tutulmaz?

Container'lar **geçicidir (ephemeral)**. Silip yeniden yaratırsan içindeki değişiklikler kaybolur. Ama veritabanı verisi ya da WordPress dosyaları kaybolmamalı.

**Volume**, verinin container'ın *dışında*, host makinede kalıcı olarak tutulduğu depolama alanıdır. Container silinse bile volume'daki veri durur; yeni container onu tekrar bağlayabilir.

> **Inception notu:** Sende iki volume olacak: biri **MariaDB'nin veritabanı dosyaları** için, biri **WordPress dosyaları** için. Böylece container'ları yıkıp yeniden kursan bile sitenin ve veritabanının içeriği kaybolmaz.
>
> **Dikkat — subject'in ince noktası:** Bu iki depolama **named volume** olmak zorunda; **bind mount yasak**. Ama subject aynı zamanda verinin host'ta `/home/login/data` altında durmasını istiyor (login = senin kullanıcı adın). Bu ikisi çelişki gibi durur ama değil: `local` driver'ın `driver_opts`'unu kullanarak isimli bir volume'u belirli bir host yoluna bağlarsın. Yani "named volume" tanımı korunur, verinin fiziksel yeri de `/home/login/data` olur. Çoğu kişinin takıldığı yer tam burası.

### 11. Docker network nedir? Container'lar birbirini nasıl bulur?

**Docker network**, container'ların birbiriyle konuşabildiği izole bir sanal ağdır. Aynı network'e bağlı container'lar birbirini **container ismiyle** (Docker'ın dahili DNS'i sayesinde) bulur.

Yani WordPress container'ı, MariaDB'ye IP adresi bilmeden sadece `mariadb` (container/servis adı) diyerek ulaşır. Docker bu ismi otomatik olarak doğru IP'ye çözer.

> **Inception notu:** Container'ları bağlamak için `docker-network` kullanman **zorunlu**. `network: host`, `--link` ve `links:` kullanımı **yasak** — bunlar eski/güvensiz yöntemler.

### 12. Port mapping nedir?

Container içindeki bir port, dış dünyaya kapalıdır ta ki sen onu host'un bir portuna eşleyene kadar. **Port mapping**, `host_portu:container_portu` şeklinde bu köprüyü kurar.

Örn. `443:443` → host'un 443 portuna gelen trafiği container'ın 443'üne yönlendirir.

> **Inception notu:** Dışarıya **sadece NGINX** açılır, o da **sadece 443 (HTTPS)** üzerinden. WordPress ve MariaDB dışarıya port açmaz; onlara sadece iç network üzerinden erişilir. Bu bir güvenlik prensibidir.

### 13. Environment variable ve `.env` nedir?

**Environment variable (ortam değişkeni)**, container'a dışarıdan verilen ayar değerleridir (kullanıcı adı, veritabanı adı vb.). Kodun içine sabit yazmak yerine dışarıdan besleriz — böylece aynı imaj farklı ayarlarla çalışabilir.

**`.env` dosyası**, bu değişkenleri toplu hâlde tuttuğun dosyadır. Compose bunu otomatik okur.

> **Inception notu:** Kullanıcı adları, veritabanı adı gibi ayarları `.env`'e koyman beklenir. **Şifreler Dockerfile'a yazılmaz** (kurallara aykırı). Hassas veriler için `.env` yerine **secret** kullanmak daha doğrudur (aşağıda).

### 14. Docker secret nedir?

**Secret**, şifre gibi hassas verileri güvenli biçimde container'a taşımanın yoludur. Değeri bir dosyada tutarsın, Docker onu container içinde özel bir konuma (`/run/secrets/...`) mount eder; imaja gömülmez, ortam değişkeninde görünmez.

> **Inception notu:** Veritabanı şifresi, WordPress admin şifresi gibi değerleri secret'larla yönetmen — ve bunları git'e atmaman — beklenir. Değerlendirme sırasında "şifre Dockerfile/env'de görünüyor mu?" diye bakılır.

### 15. Restart policy nedir?

Bir container çökerse ne olacağını belirleyen kuraldır. `restart: always` gibi bir ayarla, container hata alıp durduğunda Docker onu **otomatik yeniden başlatır**.

> **Inception notu:** Container'ların çöktüğünde kendi kendine ayağa kalkması (restart) proje kurallarında **zorunlu**.

### 16. Docker Compose nedir? `docker`'dan farkı?

Düz Docker ile her container'ı ayrı ayrı, uzun komutlarla elle başlatırsın. **Docker Compose**, **birden fazla container'ı tek bir dosyada tanımlayıp tek komutla** ayağa kaldırmanı sağlar.

`docker compose up` dediğinde; ağları, volume'ları, tüm servisleri okur ve doğru sırayla başlatır. `docker compose down` ile hepsini temizce kapatırsın.

Yani Compose = çok container'lı uygulamaların orkestra şefi.

### 17. `docker-compose.yml` nedir? İçinde ne olur?

Compose'un okuduğu **tarif dosyası**. Tüm altyapını burada tanımlarsın:
- `services:` → her container (nginx, wordpress, mariadb) burada tanımlanır; hangi Dockerfile'dan build edilecek, hangi porta bağlanacak, hangi volume/network'e ekli olacak, hangi env'i kullanacak.
- `volumes:` → kalıcı depolama tanımları.
- `networks:` → container'ların bağlanacağı ağ tanımları.

> **Inception notu:** Projenin kalbi bu dosyadır. Tek `docker-compose.yml` içinde nginx + wordpress + mariadb servislerini, iki volume'u ve bir network'ü tanımlarsın. Değerlendirici genelde en çok bu dosyaya ve Dockerfile'lara bakar.

### 18. YAML nedir? Neden kullanılıyor?

**YAML** ("YAML Ain't Markup Language"), insan tarafından kolay okunup yazılabilen bir **veri/konfigürasyon formatıdır**. Girintilerle (indentation) hiyerarşi kurar — süslü parantez yok, boşluklar anlam taşır.

`docker-compose.yml` bir YAML dosyasıdır. Kullanılma sebebi: konfigürasyonu düz metin gibi okunur tutmak. Dikkat: YAML'da **girinti (indent) çok hassastır** — bir boşluk hatası tüm dosyayı bozar, TAB kullanma, boşluk kullan.

> Senin "docker yaml nedir?" sorusunun cevabı tam olarak bu: Docker'ın kendi bir "yaml"ı yok; Compose'un ayar dosyası YAML formatında yazılmış bir dosya. "Docker YAML" derken kastedilen genelde `docker-compose.yml`.

### 19. `.conf` / `.cnf` gibi dosyalar nedir?

Bunlar **servislerin kendi konfigürasyon dosyalarıdır** — Docker'a ait değil, içinde çalışan programa ait.

- **`nginx.conf`** → NGINX'e "hangi portu dinle, TLS sertifikan nerede, PHP isteklerini nereye yönlendir" der.
- **`my.cnf` / `.cnf`** → MariaDB/MySQL'in ayar dosyası (dinlenecek adres, karakter seti vb.).
- **`php.ini`, `www.conf`** → PHP ve PHP-FPM ayarları.

> **Inception notu:** Kendi `nginx.conf`'unu yazıp (TLS 1.2/1.3 zorunlu, sadece 443) imaja `COPY` edeceksin. Yani "config dosyası yazma"yı da öğreniyorsun — hazır ayarları çekmek yok.

---
---

# BÖLÜM 2 — MariaDB

## Soru Listesi

1. MariaDB nedir? MySQL ile ilişkisi ne?
2. "İlişkisel veritabanı" ne demek?
3. Inception'da MariaDB neden var, ne işi görür?
4. Veritabanı, tablo, kullanıcı, yetki (privilege) kavramları nedir?
5. MariaDB hangi portu kullanır?
6. Veri container silinince kaybolmasın diye ne yaparız?
7. MariaDB container'ı ilk açıldığında ne kurulmalı (init)?
8. `.cnf` / `my.cnf` MariaDB'de ne işe yarar?
9. MariaDB'yi container'da PID 1 olarak nasıl doğru çalıştırırız?

## Cevaplar

### 1. MariaDB nedir? MySQL ile ilişkisi?

**MariaDB**, popüler **MySQL** veritabanının açık kaynaklı bir çatallanmasıdır (fork). MySQL'in Oracle'a geçmesinden sonra, orijinal geliştiriciler tarafından tamamen özgür kalması için oluşturuldu. Büyük ölçüde MySQL ile uyumludur — aynı komutlar, aynı mantık.

### 2. "İlişkisel veritabanı" ne demek?

Veriyi **tablolar** hâlinde (satır ve sütunlar) tutan, tablolar arasında **ilişkiler** kurulabilen veritabanı türü. SQL diliyle sorgulanır. Örneğin WordPress'te "yazılar" tablosu, "kullanıcılar" tablosu ayrı durur ama birbirine bağlıdır.

### 3. Inception'da MariaDB neden var?

WordPress'in **tüm içeriği** bir veritabanında tutulur: yazılar, sayfalar, kullanıcılar, ayarlar, yorumlar... MariaDB bu verinin saklandığı yerdir. WordPress'in "hafızası" MariaDB'dedir; MariaDB olmadan site çalışmaz.

### 4. Veritabanı / tablo / kullanıcı / yetki nedir?

- **Veritabanı (database):** İlgili tabloların toplandığı kap (örn. `wordpress` adında bir veritabanı).
- **Tablo (table):** Belirli tipte verinin tutulduğu satır–sütun yapısı (örn. `wp_posts`).
- **Kullanıcı (user):** Veritabanına erişen kimlik (örn. `wp_user`).
- **Yetki (privilege):** O kullanıcının ne yapabileceği (okuma, yazma, silme vb.).

> **Inception notu:** Sen bir veritabanı, bir de o veritabanına erişecek kullanıcı oluşturur, kullanıcıya gerekli yetkileri verirsin. WordPress bu kullanıcıyla veritabanına bağlanır.

### 5. Hangi portu kullanır?

MariaDB/MySQL varsayılan olarak **3306** portunu kullanır.

> **Inception notu:** Bu port **dışarıya açılmaz**; sadece Docker iç network'ünde WordPress container'ına erişilebilir olması yeterli.

### 6. Veri kaybolmasın diye ne yaparız?

MariaDB'nin veri klasörünü (`/var/lib/mysql`) bir **volume**'a bağlarız. Böylece container silinse bile veritabanı dosyaları host'ta kalır ve yeni container aynı veriyle devam eder.

### 7. Container ilk açıldığında ne kurulmalı (init)?

İlk kalkışta bir **başlangıç script'i** çalışır ve şunları yapar:
- Veritabanını başlatır (yoksa oluşturur),
- Proje için gereken veritabanını (`wordpress` gibi) yaratır,
- Kullanıcıyı oluşturup şifresini (secret'tan) atar,
- Kullanıcıya yetkileri verir,
- (Genelde) root şifresini ayarlar.

Bunu, "veritabanı zaten kurulu mu?" kontrolüyle yaparsın ki her açılışta sıfırdan kurmasın (aksi hâlde volume'daki mevcut veri bozulur/çakışır).

### 8. `my.cnf` MariaDB'de ne işe yarar?

MariaDB'nin ayar dosyasıdır. Örneğin veritabanının hangi adresten bağlantı kabul edeceği (`bind-address`), karakter seti gibi ayarlar burada tanımlanır. Container'da diğer servislerin (WordPress) bağlanabilmesi için doğru dinleme ayarını burada yaparsın.

### 9. MariaDB'yi PID 1 olarak doğru çalıştırmak

Init işlerini yaptıktan sonra, container'ı ayakta tutacak asıl süreç **`mysqld`** olmalı ve **ön planda** kalmalı. Hacky bekleme döngüleri yok; veritabanı sürecinin kendisi container'ın PID 1'i olur.

---
---

# BÖLÜM 3 — WordPress

## Soru Listesi

1. WordPress nedir? Ne işe yarar?
2. WordPress hangi teknolojiyle çalışır? (PHP, php-fpm)
3. `php-fpm` nedir? Neden ayrı çalıştırılır?
4. Inception'da WordPress container'ı neden NGINX içermiyor?
5. WordPress veritabanına nasıl bağlanır? (`wp-config.php`)
6. WordPress dosyaları neden bir volume'da tutulur?
7. `wp-cli` nedir, ne işe yarar?
8. WordPress container'ı ilk açıldığında ne yapılmalı?

## Cevaplar

### 1. WordPress nedir?

**WordPress**, dünyanın en yaygın **içerik yönetim sistemidir (CMS)**. Kod yazmadan blog/site kurup içerik yönetmeni sağlar. İnternetteki sitelerin çok büyük bir kısmı WordPress ile çalışır. Inception'da senin ayağa kaldıracağın "asıl site" budur.

### 2. Hangi teknolojiyle çalışır?

WordPress **PHP** ile yazılmıştır. PHP kodu, gelen web isteklerini işleyip HTML üretir. Web sunucusu (NGINX) PHP'yi doğrudan çalıştıramaz; araya **php-fpm** girer.

### 3. `php-fpm` nedir? Neden ayrı?

**PHP-FPM** (FastCGI Process Manager), PHP kodunu çalıştıran bir servistir. NGINX bir PHP isteği aldığında, isteği **FastCGI** protokolüyle php-fpm'e iletir; php-fpm kodu çalıştırıp sonucu geri verir, NGINX da onu tarayıcıya gönderir.

Ayrı olmasının sebebi: web sunucusu (statik dosyalar, TLS) ile uygulama çalıştırma (PHP) sorumluluklarını ayırmak. Her biri kendi işine odaklanır, ölçeklemesi ve yönetimi kolaylaşır.

### 4. WordPress container'ı neden NGINX içermiyor?

Çünkü Inception'ın kuralı: **her container tek bir servis** çalıştırır. WordPress container'ı sadece **WordPress + php-fpm** çalıştırır. Web sunucusu (NGINX) ayrı bir container'dır. Bu, "tek container = tek sorumluluk" prensibinin uygulanmasıdır ve değerlendirmede aranır.

### 5. WordPress veritabanına nasıl bağlanır?

`wp-config.php` dosyası üzerinden. Bu dosyada veritabanı adı, kullanıcı, şifre ve **veritabanı host'u** yazar. Host olarak MariaDB container'ının **ismini** verirsin (örn. `mariadb`) — Docker network DNS'i bunu doğru adrese çözer.

### 6. WordPress dosyaları neden volume'da?

WordPress dosyaları (yüklenen görseller, temalar, eklentiler) container silinince kaybolmasın diye bir **volume**'da tutulur. Ayrıca bu volume, NGINX ve WordPress container'ları arasında **paylaşılır** — çünkü NGINX'in de aynı dosyalara erişmesi gerekir (aşağıda 4. bölümde detay var).

### 7. `wp-cli` nedir?

**WP-CLI**, WordPress'i komut satırından yönetmeni sağlayan araçtır. Kurulumu tarayıcı sihirbazıyla elle yapmak yerine; WP-CLI ile script içinde WordPress'i indirip kurabilir, admin kullanıcısı ve normal kullanıcı oluşturabilir, ayarları otomatik yapabilirsin.

> **Inception notu:** Kurulumu elle değil, **otomatik** yapman beklenir — işte bunu WP-CLI ile başlangıç script'inde hallederesin.

### 8. WordPress container'ı ilk açıldığında ne yapılmalı?

Başlangıç script'i tipik olarak:
- MariaDB'nin hazır olmasını **bekler** (veritabanı ayağa kalkmadan bağlanamaz),
- WP-CLI ile WordPress'i indirir/kurar,
- `wp-config`'i env/secret değerleriyle oluşturur,
- Admin ve normal kullanıcıyı oluşturur,
- Son olarak **php-fpm'i ön planda** çalıştırır (PID 1).

---
---

# BÖLÜM 4 — ÜÇÜNÜN İLİŞKİSİ ve INCEPTION'DA KULLANIMI

## Soru Listesi

1. NGINX + WordPress + MariaDB birbirine nasıl bağlanır? İstek zinciri nasıl işler?
2. Container'lar birbirini nasıl bulur (isimle mi, IP ile mi)?
3. Volume'lar bu üçlüde nasıl paylaşılır?
4. Docker Compose bu üçlüyü nasıl bir arada yönetir?
5. Bu mimari Inception'da bize ne kolaylık sağlıyor?
6. Servislerin başlama sırası neden önemli?

## Cevaplar

### 1. İstek zinciri: bir sayfa açıldığında ne olur?

Kullanıcı `https://login.42.fr` yazınca olay şöyle akar:

```
Tarayıcı ──HTTPS/443──► NGINX ──FastCGI/9000──► WordPress(php-fpm) ──SQL/3306──► MariaDB
        ◄───HTML──────       ◄─────HTML───────                    ◄────veri───
```

1. **NGINX** (tek giriş kapısı, 443/TLS) isteği alır. Statikse kendi verir; PHP gerekiyorsa...
2. İsteği **FastCGI** ile **WordPress'in php-fpm**'ine yollar.
3. WordPress kodu çalışır; içeriğe (yazı, ayar) ihtiyaç varsa **MariaDB**'ye SQL sorgusu atar.
4. **MariaDB** veriyi döner → WordPress HTML üretir → NGINX tarayıcıya gönderir.

Yani sıralı bir zincir: **NGINX = kapıcı/güvenlik, WordPress = beyin, MariaDB = hafıza.**

### 2. Container'lar birbirini nasıl bulur?

Hepsi aynı **docker-network**'e bağlıdır. Birbirlerine **IP ile değil, servis/container ismiyle** ulaşırlar (Docker'ın dahili DNS'i sayesinde):
- NGINX config'inde PHP isteği `wordpress:9000`'e gider.
- `wp-config.php`'de veritabanı host'u `mariadb` yazar.

İsimlerle çalışmak, IP'ler değişse bile sistemi bozmaz — bu yüzden `--link` gibi eski yöntemlere gerek kalmaz (zaten yasak).

### 3. Volume'lar nasıl paylaşılır?

İki volume var:
- **DB volume** → sadece **MariaDB** kullanır (`/var/lib/mysql`). Veritabanı burada kalıcı.
- **WordPress volume** → **hem WordPress hem NGINX** container'ına mount edilir. Çünkü:
  - WordPress (php-fpm) PHP dosyalarını **çalıştırır**,
  - NGINX aynı klasördeki statik dosyaları (görsel, css) **servis eder** ve PHP isteklerini yönlendirir.
  - İkisinin de **aynı dosyalara** bakması gerektiği için volume paylaşılır.

### 4. Docker Compose üçlüyü nasıl yönetir?

Tek `docker-compose.yml`'de üçünü de tanımlarsın. Compose şunları tek komutla (`docker compose up`) yapar:
- Her servisi kendi Dockerfile'ından build eder,
- Ortak network'ü kurar, container'ları ona bağlar,
- Volume'ları oluşturup doğru container'lara mount eder,
- Env/secret'ları dağıtır,
- Restart policy'leri uygular.

Böylece 3 container + 2 volume + 1 network'lük bir altyapıyı **tek dosyadan** yönetirsin. Bütün proje "tek komutla kalkıp tek komutla temizlenen" bir sisteme dönüşür.

### 5. Bu mimari bize ne kolaylık sağlıyor?

- **İzolasyon:** Bir servis çökse diğerleri etkilenmez; her biri ayrı ayrı yeniden başlatılabilir.
- **Tek sorumluluk:** Her container tek iş yapar → hata ayıklaması, güncellemesi kolay.
- **Taşınabilirlik:** Tüm altyapı kod olarak tanımlı (Dockerfile + compose) → başka makinede birebir aynı kurulur.
- **Tekrarlanabilirlik:** `down` + `up` ile sistemi baştan, temiz kurabilirsin; volume'lar sayesinde verin durur.
- **Güvenlik:** Dışarıya sadece NGINX/443 açık; DB ve PHP dış dünyaya kapalı, sadece iç ağda.
- **Öğrenme değeri:** "Gerçek dünyada bir web altyapısı nasıl parçalanır ve ayağa kaldırılır"ı bizzat inşa ederek öğrenirsin — Inception'ın asıl amacı budur.

### 6. Başlama sırası neden önemli?

Zincir aşağıdan yukarı kurulur:
1. Önce **MariaDB** hazır olmalı (hafıza),
2. Sonra **WordPress** ona bağlanabilmeli (beyin),
3. En son **NGINX** WordPress'e istek yollayabilmeli (kapı).

Bu yüzden WordPress'in başlangıç script'i "MariaDB hazır mı?" diye **bekler** (Compose'un `depends_on`'ı sadece *başlatma sırasını* verir, ama servisin *içeride hazır olmasını* garanti etmez — bu yüzden script içinde ayrıca beklemek gerekir). Bu ayrım, birçok kişinin takıldığı ince bir noktadır; şimdiden bilmen iyi olur.

---
---

## Sonraki adım için mini yol haritası

1. **Docker temelleri**: küçük bir `Dockerfile` yaz, build et, çalıştır, `exec` ile içine gir. (Bölüm 1)
2. **Tek servisle Compose**: sadece NGINX'i compose ile ayağa kaldır, 443'ten TLS ile eriş.
3. **MariaDB ekle**: init script'iyle veritabanı + kullanıcı oluştur, volume bağla.
4. **WordPress ekle**: WP-CLI ile otomatik kur, MariaDB'ye bağla, WordPress volume'unu NGINX ile paylaş.
5. **Birleştir & sağlamlaştır**: network, secret, restart policy, PID 1 kurallarını gözden geçir.

Bir sonraki oturumda istersen bu adımlardan birini seçip birlikte **satır satır** ilerleyebiliriz.

---
---

# BÖLÜM 5 — SUBJECT'E GÖRE KESİN KURALLAR ve İNCE NOKTALAR (v5.3)

*Bu bölüm, yüklediğin resmî konuyla (Inception v5.3) rehberi bire bir hizalamak için eklendi. Kavramları yukarıda öğrendin; burada "değerlendirmede tam olarak neye bakılıyor" var.*

## 5.1 — Zorunlu yapı ve isimlendirme kuralları

- **VM içinde** yapılacak. Tüm proje bir sanal makinede çalışır.
- Konfigürasyon dosyaları **`srcs/`** klasöründe; kökte bir **`Makefile`** olacak ve tüm uygulamayı `docker-compose.yml` üzerinden ayağa kaldıracak.
- **Her Docker imajının adı, karşılık geldiği servisin adıyla aynı olmalı** (imaj `nginx` → servis `nginx`).
- **Her servis ayrı container**; her servisin **kendi Dockerfile'ı** olacak.
- Temel imaj: **Alpine veya Debian'ın bir önceki (penultimate) stabil sürümü**. En son sürüm değil.
- **Hazır imaj çekmek yasak** (Alpine/Debian temel imajı hariç). Yani `FROM wordpress`, `FROM mariadb` gibi şeyler → başarısızlık.

## 5.2 — Volume inceliği (çok kişinin takıldığı yer)

- İki depolama **named volume** olacak, **bind mount yasak**.
- Ama veriler host'ta **`/home/login/data`** altında duracak (`login` = senin kullanıcı adın).
- Çözüm: `local` driver + `driver_opts` ile isimli volume'u bu yola bağlamak. Tanım "named volume" kalır, veri de istenen klasörde olur.

## 5.3 — Ağ ve giriş noktası

- `docker-compose.yml`'de **network satırı bulunmak zorunda**.
- **`network: host`, `--link`, `links:` yasak.**
- Dışarıya **tek giriş noktası NGINX**, **sadece port 443**, **sadece TLSv1.2 / TLSv1.3**.
- MariaDB ve WordPress dışarıya port açmaz.

## 5.4 — PID 1 / sonsuz döngü yasağı

- Container'ı ayakta tutmak için **`tail -f`, `bash`, `sleep infinity`, `while true`** gibi hileler **yasak** — entrypoint script'lerinde de.
- Doğrusu: asıl servisi **foreground'da daemon** olarak PID 1 yapmak (nginx `daemon off;`, `php-fpm -F`, `mysqld`).
- Container'lar **çöktüğünde restart** etmeli (`restart: always`).

## 5.5 — Güvenlik / gizli bilgiler

- **`latest` tag yasak.**
- **Dockerfile'da şifre bulunmayacak.**
- **Environment variable kullanımı zorunlu**, **`.env` dosyası zorunlu.**
- Hassas veriler için **Docker secrets şiddetle önerilir**. Git'te açıkta bulunan herhangi bir credential / API key / şifre → **doğrudan başarısızlık**.
- Örnek yapıda kökte bir **`secrets/`** klasörü olur (`credentials.txt`, `db_password.txt`, `db_root_password.txt`) ve bunlar **`.gitignore`**'da olmalı.

## 5.6 — WordPress kullanıcıları (atlanan bir madde!)

- Veritabanında **iki kullanıcı** olacak, biri **yönetici (admin)**.
- **Yönetici kullanıcı adı** `admin`/`Admin`/`administrator`/`Administrator` içeremez (örn. `admin`, `admin-123`, `Administrator` → yasak). Değerlendiren bunu **kontrol eder**, tuzak maddedir.

## 5.7 — Alan adı

- **`login.42.fr`** senin lokal IP'ne yönlenecek (`login` = kullanıcı adın). Genelde container içinde/host'ta `/etc/hosts` ayarıyla yapılır.

## 5.8 — Beklenen klasör iskeleti (özet)

```
.
├── Makefile
├── secrets/            # credentials.txt, db_password.txt, db_root_password.txt (gitignore!)
└── srcs/
    ├── docker-compose.yml
    ├── .env
    └── requirements/
        ├── mariadb/    (Dockerfile, .dockerignore, conf/, tools/)
        ├── nginx/      (Dockerfile, .dockerignore, conf/, tools/)
        ├── wordpress/  (Dockerfile, ...)
        ├── tools/
        └── bonus/
```

## 5.9 — Teslim için zorunlu dökümanlar (v5.3'te belirginleşti)

Kökte, Markdown olarak:
- **`README.md`** — İlk satır *italik* ve şu olmalı: *This project has been created as part of the 42 curriculum by <login>*. İçinde **Description**, **Instructions**, **Resources** (klasik kaynaklar + **AI'ı hangi görevlerde/parçalarda kullandığın**) ve bir **Project description** bölümü. Bu son bölümde şu **dört karşılaştırma** olmalı:
  1. **Virtual Machines vs Docker**
  2. **Secrets vs Environment Variables**
  3. **Docker Network vs Host Network**
  4. **Docker Volumes vs Bind Mounts**
  > İyi haber: bu dört karşılaştırmanın cevapları yukarıdaki 1. ve 4. bölümlerde zaten var. README'yi yazarken oradan besleneceksin.
- **`USER_DOC.md`** — Son kullanıcı/yönetici için: stack hangi servisleri sağlar, proje nasıl başlatılır/durdurulur, siteye ve admin paneline nasıl erişilir, credential'lar nerede, servislerin düzgün çalıştığı nasıl kontrol edilir.
- **`DEV_DOC.md`** — Geliştirici için: ortamı sıfırdan kurma (ön koşullar, config, secrets), Makefile + Compose ile build/başlatma, container ve volume yönetim komutları, verinin nerede saklandığı ve nasıl kalıcı olduğu.
- README **İngilizce** olmak zorunda.

## 5.10 — Bonus (yalnızca mandatory kusursuzsa değerlendirilir)

Her ek servis yine **kendi Dockerfile'ı + kendi container'ı** ile. Liste: **redis cache** (WordPress önbelleği), **FTP server** (WordPress volume'una bağlı), **PHP olmayan bir statik site**, **Adminer**, ve **kendi seçtiğin bir servis** (savunmada gerekçelendireceksin). Bonusta ekstra port açabilirsin. Uyarı: **mandatory kısım kusursuz değilse bonusa hiç bakılmaz.**

## 5.11 — Savunma / AI kullanımı üzerine (subject'in IV. bölümü)

Subject'in ayrı bir "AI Instructions" bölümü var ve özü şu: AI'ı **tekrarlayan işleri azaltmak** ve fikir/tasarım için kullan, ama **anlamadığın hiçbir şeyi projene koyma**. Değerlendirmede her satırı, her tercihi **kendin açıklayabilmelisin**; açıklayamazsan projeden kalırsın. Peer review'ı (akran kontrolü) ciddiye al.

> Bu yüzden benimle çalışırken hedefimiz "hazır cevap" değil, **anlaman**. Bir Dockerfile ya da compose satırı yazdığımızda "bu satır neden var, kaldırırsak ne olur" diye birlikte konuşacağız ki savunmada rahat edesin.

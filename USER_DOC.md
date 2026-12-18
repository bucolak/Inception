# User documentation

## What this stack provides

This project runs a WordPress website over HTTPS. It is made of three services, each in its own container:

- **nginx**: receives all requests on port 443 (HTTPS only, TLS 1.2 / 1.3)
- **wordpress**: runs the WordPress site with PHP-FPM
- **mariadb**: stores the site's database (posts, users, settings)

Only nginx can be reached from outside. WordPress and MariaDB are only reachable inside the Docker network.

## Starting and stopping

All commands are run from the root of the repository.

- `make`: builds the images (if needed) and starts the site
- `make down`: stops the site. Posts, users and uploaded files are kept.
- `make fclean`: stops the site and **deletes all data**. Use it only to start completely fresh.

## Accessing the site

- Website: `https://bucolak.42.fr`
- Administration panel: `https://bucolak.42.fr/wp-admin`

The browser will show a certificate warning because the certificate is self-signed. Choose "Advanced" and continue to the site. The connection is still encrypted.

There are two WordPress accounts:

- the **administrator** (`WP_ADMIN_USER`), who can manage everything
- a regular **author** (`WP_USER`), who can only write and publish posts

## Credentials

The passwords are stored as Docker secrets in the `secrets/` folder at the root of the repository. The other settings (domain, usernames, emails) are in `srcs/.env`. Neither is in the Git repository, so they have to be created on each machine (see `DEV_DOC.md`).

- Administrator login for `/wp-admin`: username `WP_ADMIN_USER` in `srcs/.env`, password `WP_ADMIN_PASSWORD` in `secrets/credentials.txt`
- Author login: username `WP_USER` in `srcs/.env`, password `WP_USER_PASSWORD` in `secrets/credentials.txt`
- MariaDB root password, only needed for maintenance: `secrets/db_root_password.txt`

Inside the containers the passwords are files in `/run/secrets/`, not environment variables, so they don't show up in `docker inspect` or `env`.

The accounts are created only on the first start. Changing a password in `secrets/` later does not update an existing site. To change a WordPress password, use the admin panel (Users > Profile), or reset everything with `make fclean` and `make`.

## Checking that everything works

See if the three containers are running:

```bash
docker ps
```

`nginx`, `wordpress` and `mariadb` should all have the status `Up`. If one of them keeps showing `Restarting`, look at its logs:

```bash
docker logs mariadb
docker logs wordpress
docker logs nginx
```

Check that the site answers over HTTPS:

```bash
curl -kI https://bucolak.42.fr
```

The first line should be `HTTP/1.1 200 OK`.

Check the database and the two WordPress users:

```bash
docker exec -it mariadb mariadb -u root -p
```

Enter the password from `secrets/db_root_password.txt`, then:

```sql
SELECT user_login FROM wordpress.wp_users;
```
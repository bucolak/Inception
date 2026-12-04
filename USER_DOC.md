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

All usernames and passwords are in `srcs/.env`. This file is not in the Git repository, so it has to be created on each machine (see `DEV_DOC.md`).

- `WP_ADMIN_USER` / `WP_ADMIN_PASSWORD`: administrator login for `/wp-admin`
- `WP_USER` / `WP_USER_PASSWORD`: author login
- `MYSQL_ROOT_PASSWORD`: MariaDB root password, only needed for maintenance

The accounts are created only on the first start. Changing a password in `.env` later does not update an existing site. To change a WordPress password, use the admin panel (Users > Profile), or reset everything with `make fclean` and `make`.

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

Enter `MYSQL_ROOT_PASSWORD`, then:

```sql
SELECT user_login FROM wordpress.wp_users;
```

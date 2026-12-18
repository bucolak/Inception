# Developer documentation

## Setting up from scratch

### Prerequisites

- A Linux VM (Debian), with a user named after your login (here `bucolak`)
- Docker Engine and the Docker Compose plugin ([installation guide](https://docs.docker.com/engine/install/debian/))
- `make`, `git` and `sudo`

Add your user to the `docker` group so you can use Docker without `sudo`, then log out and back in:

```bash
sudo usermod -aG docker $USER
```

### Getting the project

```bash
git clone <repository-url> inception
cd inception
```

### Configuration files

Two things are not in the repository and must be created by hand: `srcs/.env` (settings) and `secrets/` (passwords).

`srcs/.env`:

```env
DOMAIN_NAME=bucolak.42.fr
DATA_PATH=/home/bucolak/data
WORDPRESS_DB_HOST=mariadb
MYSQL_DATABASE=wordpress
MYSQL_USER=...
WP_TITLE=Inception
WP_ADMIN_USER=...
WP_ADMIN_EMAIL=...
WP_USER=...
WP_USER_EMAIL=...
```

`secrets/` at the root of the repository:

| File | Content |
|---|---|
| `db_password.txt` | only the password of the WordPress database user |
| `db_root_password.txt` | only the MariaDB root password |
| `credentials.txt` | two lines: `WP_ADMIN_PASSWORD=...` and `WP_USER_PASSWORD=...` |

Notes:

- `WP_ADMIN_USER` must not contain "admin" or "administrator".
- `db_password.txt` and `db_root_password.txt` contain only the password, without a `NAME=` prefix: the entrypoints read them with `cat`. `credentials.txt` keeps the `NAME=value` format because the WordPress entrypoint loads it with `.`.
- Use only letters and digits in the passwords (no spaces, quotes or `$`).
- `DATA_PATH` is used by `docker-compose.yml` for the volume folders. Keep it the same as `DATA_DIR` in the Makefile.
- Don't rename `WORDPRESS_DB_HOST` to `MYSQL_HOST`: the MariaDB client reads `MYSQL_HOST` by itself and the first-run setup breaks.
- `srcs/.env` and `secrets/` are listed in `.gitignore`. Check with `git status` that they never appear before committing.

Then point the domain to the machine by adding this line to `/etc/hosts`:

```text
127.0.0.1 bucolak.42.fr
```

## Building and launching

The Makefile wraps `docker compose -f srcs/docker-compose.yml`:

| Rule | What it does |
|---|---|
| `make` | creates `/home/bucolak/data/{mariadb,wordpress}`, builds the images, starts the containers |
| `make down` | stops and removes the containers and the network |
| `make clean` | `down` + removes the volumes and the images |
| `make fclean` | `clean` + deletes `/home/bucolak/data` (needs `sudo`) |
| `make re` | `fclean` + `make` |

Compose builds each image from `srcs/requirements/<service>/Dockerfile` and tags it `<service>:1.0` (`pull_policy: build`, so it never pulls these names from Docker Hub). The startup scripts are in `srcs/requirements/<service>/tools/`, the config files in `conf/`. All containers use `restart: always`. The start order is mariadb, wordpress, nginx (`depends_on`). Because `depends_on` does not wait for a service to be ready, the WordPress entrypoint waits for MariaDB with `mariadb-admin ping`.

On the first start:

1. MariaDB reads its passwords from `/run/secrets/`, writes the SQL for the database, the WordPress database user and the root password into `/tmp/init.sql`, and starts with `--init-file` so the server runs it once at startup.
2. WordPress reads its passwords from `/run/secrets/`, waits for MariaDB, creates `wp-config.php`, installs the site and creates the two users with WP-CLI.

On later starts these steps are skipped because the data already exists.

## Useful commands

```bash
docker compose -f srcs/docker-compose.yml ps        # status of the containers
docker compose -f srcs/docker-compose.yml logs -f   # follow the logs of all services
docker exec -it wordpress bash                      # open a shell in a container
docker exec -it mariadb mariadb -u root -p          # open a MariaDB session
docker volume ls                                    # list volumes
docker volume inspect srcs_mariadb-data             # see where a volume stores its data
docker network inspect srcs_inception               # see the network and container IPs
docker exec wordpress env | grep -i pass            # empty: passwords are secrets, not env vars
docker exec mariadb ls /run/secrets                 # secrets given to a container
```

After changing a Dockerfile or a script, run `make` again: `--build` rebuilds only the images that changed.

## Where the data is stored

There are two named volumes:

- `mariadb-data`, mounted at `/var/lib/mysql` in the mariadb container (the database)
- `wordpress_data`, mounted at `/var/www/html` in the wordpress and nginx containers (the site files, `wp-config.php`, uploads)

Both are declared with the `local` driver and the `device` option (`${DATA_PATH}` from `srcs/.env`), so their data lives on the host in:

```text
/home/bucolak/data/mariadb
/home/bucolak/data/wordpress
```

The data survives `make down`, container crashes and VM reboots, because it is outside the containers. `docker compose down -v` (`make clean`) only removes the volume definitions, the files in `/home/bucolak/data` stay. Only `make fclean` deletes them.
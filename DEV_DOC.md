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

`srcs/.env` is not in the repository and must be created by hand. It holds all the configuration and passwords:

```env
DOMAIN_NAME=bucolak.42.fr
WORDPRESS_DB_HOST=mariadb
MYSQL_DATABASE=wordpress
MYSQL_USER=...
MYSQL_PASSWORD=...
MYSQL_ROOT_PASSWORD=...
WP_TITLE=Inception
WP_ADMIN_USER=...
WP_ADMIN_PASSWORD=...
WP_ADMIN_EMAIL=...
WP_USER=...
WP_USER_EMAIL=...
WP_USER_PASSWORD=...
```

Notes:

- `WP_ADMIN_USER` must not contain "admin" or "administrator".
- Don't rename `WORDPRESS_DB_HOST` to `MYSQL_HOST`: the MariaDB client reads `MYSQL_HOST` by itself and the first-run setup breaks.
- `.env` is listed in `.gitignore`. Check with `git status` that it never appears before committing.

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

Compose builds each image from `srcs/requirements/<service>/Dockerfile` and tags it `<service>:1.0`. The start order is mariadb, wordpress, nginx (`depends_on`). Because `depends_on` does not wait for a service to be ready, the WordPress entrypoint waits for MariaDB with `mariadb-admin ping`.

On the first start:

1. MariaDB creates the database, the WordPress database user and the root password.
2. WordPress creates `wp-config.php`, installs the site and creates the two users with WP-CLI.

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
```

After changing a Dockerfile or a script, run `make` again: `--build` rebuilds only the images that changed.

## Where the data is stored

There are two named volumes:

- `mariadb-data`, mounted at `/var/lib/mysql` in the mariadb container (the database)
- `wordpress_data`, mounted at `/var/www/html` in the wordpress and nginx containers (the site files, `wp-config.php`, uploads)

Both are declared with the `local` driver and the `device` option, so their data lives on the host in:

```text
/home/bucolak/data/mariadb
/home/bucolak/data/wordpress
```

The data survives `make down`, container crashes and VM reboots, because it is outside the containers. `docker compose down -v` (`make clean`) only removes the volume definitions, the files in `/home/bucolak/data` stay. Only `make fclean` deletes them.

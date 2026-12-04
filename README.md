*This project has been created as part of the 42 curriculum by bucolak.*

# Inception

## Description

Inception is a system administration project. The goal is to set up a small web infrastructure with Docker Compose, where each service runs in its own container built from my own Dockerfile.

The stack serves a WordPress site over HTTPS with three containers:

- **nginx**: the only entry point, on port 443 with TLS 1.2 / 1.3 only
- **wordpress**: WordPress with PHP-FPM, no web server inside
- **mariadb**: the WordPress database

All images are built from `debian:bookworm`. No ready-made service images are used.

## Instructions

You need a Linux VM with Docker, Docker Compose, `make` and `sudo`.

1. Create `srcs/.env` with these variables (this file holds the passwords and is never committed):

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

2. Add `127.0.0.1 bucolak.42.fr` to `/etc/hosts`.

3. Run `make`. Other rules: `make down` stops the containers, `make clean` also removes the volumes and images, `make fclean` also deletes the data in `/home/bucolak/data`, `make re` rebuilds everything from scratch.

4. Open `https://bucolak.42.fr` (admin panel: `/wp-admin`). The certificate is self-signed, so the browser shows a warning, but the connection is encrypted.

## Project description

The browser talks only to nginx on port 443. nginx serves static files itself and sends PHP requests to `wordpress:9000` (PHP-FPM). WordPress reads and writes its data in `mariadb:3306`. The three containers share a private bridge network called `inception`, and nginx and wordpress share the WordPress files volume.

Each service has its own folder in `srcs/requirements/` with a Dockerfile, plus a config file or an `entrypoint.sh` when needed. The Makefile wraps the `docker compose` commands.

### Main design choices

- Every service runs in the foreground as PID 1 (`exec mariadbd`, `exec php-fpm8.2 -F`, `nginx -g "daemon off;"`), so Docker can restart it after a crash and stop it cleanly. No `tail -f` or infinite loops.
- The entrypoint scripts only run the setup on the first start. MariaDB uses a temporary server with `--skip-networking` to create the database and users, then starts the real server with `exec`.
- `depends_on` only sets the start order, so the WordPress entrypoint waits for MariaDB with `mariadb-admin ping` before installing.
- WP-CLI creates `wp-config.php`, installs WordPress and creates two users: an administrator (no "admin" in the name) and an author.
- Images are tagged `:1.0` instead of `latest`, and every container uses `restart: unless-stopped`.

### Virtual Machines vs Docker

A VM runs a full operating system with its own kernel, so it is heavy but strongly isolated. A container shares the host kernel and only isolates processes, network and files, so it is light and starts in seconds. Here the containers run inside a VM.

### Secrets vs Environment Variables

Environment variables are easy to use but visible with `docker inspect` or `env` inside the container. Docker secrets are mounted as files in `/run/secrets/` and stay out of the environment, so they are safer. I used environment variables from `srcs/.env`, which is in `.gitignore`, and no password is written in a Dockerfile or script.

### Docker Network vs Host Network

On a bridge network each container has its own IP and ports, and containers find each other by name through Docker's DNS. Only published ports are reachable from outside. With `network: host`, the container uses the host network directly with no isolation. I use a bridge network where only nginx publishes port 443.

### Docker Volumes vs Bind Mounts

A named volume is managed by Docker and used by its name. A bind mount plugs a specific host folder into the container by its path. I use two named volumes, one for the database and one for the WordPress files. Their data is stored in `/home/bucolak/data` using the `local` driver with the `device` option, but they are still Docker-managed volumes.

## Resources

- [Docker documentation](https://docs.docker.com/)
- [Dockerfile best practices](https://docs.docker.com/build/building/best-practices/)
- [Docker Compose](https://docs.docker.com/compose/)
- [NGINX: configuring HTTPS servers](https://nginx.org/en/docs/http/configuring_https_servers.html)
- [MariaDB Knowledge Base](https://mariadb.com/kb/en/)
- [WP-CLI commands](https://developer.wordpress.org/cli/commands/)
- [Docker and the PID 1 problem](https://blog.phusion.nl/2015/01/20/docker-and-the-pid-1-zombie-reaping-problem/)

### How I used AI

I used Claude as a tutor during the project. It explained the concepts I didn't understand (PID 1, the temporary MariaDB server, volumes, networking, TLS) until I could explain them myself, and helped me understand error messages when something broke. I wrote and tested the Dockerfiles and scripts step by step and ran every test myself. I also used it to help draft this README, then reviewed and edited it.

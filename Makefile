.PHONY: init up down ps logs backup restore health

init:            ## first run: create .env and SSL certificate
	@test -f .env || cp .env.example .env
	@chmod +x scripts/*.sh
	./scripts/init-ssl.sh

up:              ## build and start everything
	docker compose up -d --build

down:
	docker compose down

ps:
	docker compose ps

logs:
	docker compose logs -f --tail=100

backup:          ## run a backup right now
	docker compose exec backup sh /usr/local/bin/backup.sh

restore:         ## make restore FILE=backups/xxx.sql.gz
	./scripts/restore.sh $(FILE)

health:
	curl -sk https://localhost/health

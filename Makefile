.PHONY: up down logs ps clean reset psql redis-cli help

help:
	@echo "TrelloLite infra targets:"
	@echo "  make up       - start postgres + redis + minio + mailhog"
	@echo "  make down     - stop all"
	@echo "  make logs     - tail logs"
	@echo "  make ps       - status"
	@echo "  make psql     - open psql shell"
	@echo "  make redis-cli- open redis-cli"
	@echo "  make clean    - down + remove containers (keeps volumes)"
	@echo "  make reset    - WIPE volumes too (DESTROYS data)"

up:
	docker compose --env-file .env up -d

down:
	docker compose --env-file .env down

logs:
	docker compose --env-file .env logs -f

ps:
	docker compose --env-file .env ps

psql:
	docker exec -it trellolite_pg psql -U $${POSTGRES_USER:-trello} -d $${POSTGRES_DB:-trello}

redis-cli:
	docker exec -it trellolite_redis redis-cli

clean:
	docker compose --env-file .env down --remove-orphans

reset:
	docker compose --env-file .env down -v --remove-orphans

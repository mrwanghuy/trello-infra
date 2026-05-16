# trello-infra

Infrastructure cho dự án TrelloLite (Postgres 16, Redis 7, MinIO, MailHog).

## Yêu cầu
- Docker + Docker Compose v2

## Khởi động local
```bash
cp .env.example .env
make up
make ps
```

Services:
| Service  | URL / Port              | Mục đích                                |
|----------|-------------------------|-----------------------------------------|
| Postgres | localhost:5432          | DB chính (Prisma)                       |
| Redis    | localhost:6379          | Cache, BullMQ                           |
| MinIO    | http://localhost:9001   | S3-compat UI (user/pass: minioadmin)    |
| MailHog  | http://localhost:8025   | Bắt mail invitation khi dev             |

## Lệnh tiện ích
- `make up` / `make down` / `make logs` / `make ps`
- `make psql` - mở psql shell trong container
- `make redis-cli` - mở redis-cli
- `make reset` - **xoá volume**, mất toàn bộ data

## Deploy
DEV / PROD theo workflow tại `.claude/skill/REEL_DEPLOY_WORKFLOW.md`.

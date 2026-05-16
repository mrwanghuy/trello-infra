# TrelloLite - Quy trình Deploy

Tài liệu này mô tả luồng deploy LOCAL → DEV → PROD cho `trello-backend` và `trello-frontend`. Convention đầy đủ xem trong `.claude/skill/REEL_DEPLOY_WORKFLOW.md`.

---

## Nguyên tắc

> Code không chạy được trên DEV thì KHÔNG được lên PROD.

- Mỗi release đi qua 2 tag từ cùng 1 commit:
  - `vX.Y.Z-rc` - release candidate, deploy lên DEV để smoke test.
  - `vX.Y.Z` - stable, chỉ tag sau khi DEV pass; deploy lên PROD.
- PROD chỉ nhận tag stable. `prod.sh` từ chối mọi tag có hậu tố `-rc`.

---

## Sơ đồ

```
LOCAL                 GITHUB            VPS DEV              GATE              VPS PROD
-----                 ------            -------              ----              --------
commit + test  --->   push tag    --->  ./dev.sh <repo>  --> smoke test  --->  ./prod.sh <repo>
                      vX.Y.Z-rc         vX.Y.Z-rc            tag stable        vX.Y.Z
                                                             vX.Y.Z
```

---

## Bước 1 - LOCAL: commit và tag rc

```bash
# trong trello-backend hoặc trello-frontend
git add -A
git commit -m "feat: ..."
git push origin main

git tag v0.1.0-rc
git push origin v0.1.0-rc
```

---

## Bước 2 - DEV: deploy rc và smoke test

SSH vào VPS DEV:

```bash
ssh my-vps-dev
./deploy/dev.sh trello-backend v0.1.0-rc
# và/hoặc
./deploy/dev.sh trello-frontend v0.1.0-rc
```

Smoke test trên DEV (URL public của DEV):
- Login với user demo.
- Tạo board, list, card.
- Check log pm2: `pm2 logs trello-backend --lines 100`.

Nếu fail: fix, push commit mới, tag lại `v0.1.0-rc` (force) hoặc bump `v0.1.1-rc`, deploy lại DEV. Không được nhảy sang PROD.

---

## Bước 3 - GATE: tag stable

Chỉ khi DEV pass:

```bash
# trên local, cùng commit đã test
git tag v0.1.0
git push origin v0.1.0
```

---

## Bước 4 - PROD: deploy stable

SSH vào VPS PROD:

```bash
ssh my-vps-prod
./deploy/prod.sh trello-backend v0.1.0
# và/hoặc
./deploy/prod.sh trello-frontend v0.1.0
```

Script sẽ:
1. Reject nếu tag có `-rc`.
2. In banner WARNING và yêu cầu gõ `DEPLOY` để xác nhận.
3. Fetch tag, checkout, `npm ci`, migrate (backend) hoặc build (frontend), `pm2 restart`.

---

## Rollback

Cả DEV và PROD đều rollback bằng cách deploy lại tag cũ:

```bash
# trên DEV
./deploy/dev.sh trello-backend v0.0.9-rc

# trên PROD
./deploy/prod.sh trello-backend v0.0.9
```

Nếu rollback do migration phá DB: khôi phục từ backup trước, rồi mới checkout tag cũ.

---

## File liên quan

- `deploy/dev.sh` - script chạy trên VPS DEV.
- `deploy/prod.sh` - script chạy trên VPS PROD (có gate xác nhận).
- `.claude/skill/REEL_DEPLOY_WORKFLOW.md` - convention chi tiết toàn dự án.

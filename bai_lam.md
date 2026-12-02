# Bài làm DevOps – ShopLite

Họ tên: Trần Minh Đức
Mã sinh viên: HCM-PTIT-085
Lớp: HCM-KS24-CNTT1
Repository: https://github.com/tranduc2601/HCM-KS24-CNTT1_DevOps_DanhGiaNangLuc

## Pha 1 (không dùng AI) – tự đánh dấu phần đã push trước mốc 1

- [x] 4.1.1 Git  - [x] 4.1.2 Nginx  - [x] 4.1.3 PostgreSQL
- [x] 4.2.1 Dockerfile  - [x] 4.2.2 docker-compose  - [x] 4.2.3 CI

## Pha 2 (được dùng AI)

### Báo cáo sự cố hệ thống junior/

| # | Hiện tượng (lỗi gì, xem ở đâu) | Nguyên nhân | Cách sửa | Kiểm chứng bằng lệnh nào |
|---|---|---|---|---|
| 1 | `docker compose -f junior/docker-compose.yml up -d` báo `service "web" depends on undefined service "api"`. | `web` khai báo `depends_on: - api` trong `junior/docker-compose.yml`, nhưng dịch vụ ứng dụng tên `shop`. | Đổi `depends_on` của `web` sang `shop` với `condition: service_healthy`. | `docker compose -f junior/docker-compose.yml config -q` |
| 2 | Container `web` báo `Are you trying to mount a directory onto a file` khi khởi tạo (`docker compose logs web`). | `junior/docker-compose.yml` gắn thư mục `./nginx` vào tệp `/etc/nginx/conf.d/default.conf`. | Sửa đường dẫn mount thành `./nginx/default.conf:/etc/nginx/conf.d/default.conf:ro`. | `docker compose -f junior/docker-compose.yml ps` thấy `web` trạng thái `Up`. |
| 3 | `shop` không kết nối được CSDL (`FATAL: database "shoplite" does not exist`) hoặc crash khi khởi động lần đầu trên volume trống. | `db` dùng `POSTGRES_DB: shop` trong khi `shop` cấu hình `DB_NAME: shoplite`; `depends_on: - db` không chờ Postgres sẵn sàng. | Đổi `POSTGRES_DB: shoplite`; thêm `healthcheck` (`pg_isready -U shoplite -d shoplite`) cho `db` và đặt `condition: service_healthy` cho `shop`. | `docker compose -f junior/docker-compose.yml down -v && docker compose -f junior/docker-compose.yml up -d --build`, rồi `docker inspect shoplite-tk-shop-1 --format '{{.RestartCount}}'` trả `0`. |
| 4 | Gọi `http://localhost:8085/api/products` qua Nginx bị `502 Bad Gateway` (`connect() failed` trong `docker compose logs web`). | `junior/nginx/default.conf` trỏ `proxy_pass http://shop:8080;`, trong khi `shop` chạy cổng `9090` (`SERVER_PORT: "9090"`). | Đổi thành `proxy_pass http://shop:9090;`, thêm `healthcheck` cổng `9090`, `restart: unless-stopped` cho 3 dịch vụ, và `mem_limit: 512m` cho `shop`. | `curl -i http://localhost:8085/api/products` trả `200`, `curl -s http://localhost:8085/actuator/health` trả `UP` và `db` `UP`. |

### Pipeline phát hành (release.yml): lỗi đã sửa

1. Đổi trigger từ `on: release: types: [published]` sang `on: push: tags: ['phat-hanh-*']` để chạy khi đẩy tag phát hành.
2. Thêm `packages: write` vào `permissions` để đẩy được image lên GHCR.
3. Bổ sung `distribution: 'temurin'` và `cache: gradle` cho `actions/setup-java@v4`, sửa `gradlew test` thành `./gradlew test --no-daemon`, và tách job `test` riêng để job `image` (`needs: test`) chỉ đẩy image khi test xanh.
4. Đổi `push: false` thành `push: true`, chuẩn hóa tên tài khoản về chữ thường cho `ghcr.io/<owner>/shoplite-shop`, gắn thêm tag `latest`, và truyền `build-args: APP_VERSION=${{ github.ref_name }}` để `/api/version` trả đúng tên tag.

### Nhật ký dùng AI

| # | Bạn hỏi AI điều gì | AI gợi ý gì | Bạn giữ / sửa / bỏ, vì sao |
|---|---|---|---|
| 1 | Đọc log lỗi `junior/docker-compose.yml` và `junior/nginx/default.conf`, tìm lý do compose không lên được và Nginx trả `502`. | AI liệt kê 4 lỗi (`depends_on: api`, mount `./nginx` vào tệp `default.conf`, lệch `POSTGRES_DB: shop` với `DB_NAME: shoplite`, sai cổng `proxy_pass` 8080) và gợi ý viết script `wait-for-it.sh` hoặc dùng `healthcheck` kèm `condition: service_healthy`. | Bỏ `wait-for-it.sh` vì phải chép thêm file vào `app/` và không báo được trạng thái `healthy` trong `docker compose ps`. Giữ `healthcheck` cho `db` và `shop` kèm `condition: service_healthy`, giữ `mem_limit: 512m` và `restart: unless-stopped`. |
| 2 | Rà lỗi `.github/workflows/release.yml` để đẩy image `ghcr.io/<tk>/shoplite-shop:<tag>` và `latest` chỉ khi test xanh. | AI gợi ý dùng `docker/metadata-action@v5` để sinh tag và dùng `SPRING_APPLICATION_JSON` để gán version. | Bỏ `docker/metadata-action@v5` và `SPRING_APPLICATION_JSON` vì dư thừa cho 2 tag cố định. Giữ bước shell `tr '[:upper:]' '[:lower:]'` chuẩn hóa owner, tách job `test` và `image` (`needs: test`), và truyền `build-args: APP_VERSION=${{ github.ref_name }}`. |
| 3 | Kiểm tra xem truyền `ARG APP_VERSION` vào `app/Dockerfile` có làm hỏng `APP_VERSION` từ `.env` của `docker-compose.yml` ở Pha 1 hay không. | AI xác nhận `ENV APP_VERSION=${APP_VERSION}` ở lúc build vẫn bị ghi đè bởi `environment` trong `docker-compose.yml` lúc chạy container. | Giữ `ARG APP_VERSION=dev` và `ENV APP_VERSION=${APP_VERSION}` trong `app/Dockerfile`, kiểm chứng chạy thử bằng `docker build --build-arg APP_VERSION=phat-hanh-1` thấy `/api/version` trả `phat-hanh-1`, còn compose gốc vẫn trả đúng giá trị từ `.env`. |

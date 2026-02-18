# phpipam — Panduan Deploy di EasyPanel

## Struktur File yang Ditambahkan

```
phpipam-master/
├── Dockerfile                    ← Build image PHP + Apache
├── docker-compose.yml            ← Untuk testing lokal
└── docker/
    ├── apache-phpipam.conf       ← Konfigurasi Apache VirtualHost
    ├── php-custom.ini            ← Konfigurasi PHP (timezone, upload, dll)
    └── entrypoint.sh             ← Script startup (tunggu DB, set permission)
```

---

## Deploy di EasyPanel (Step by Step)

### Langkah 1 — Upload Source ke GitHub/GitLab

EasyPanel butuh source dari Git repo atau image Docker.
Push folder `phpipam-master` ini ke GitHub kamu (pastikan file `Dockerfile` ikut ter-push).

### Langkah 2 — Buat Service Database (MariaDB)

Di EasyPanel, buat **App** baru → pilih template **MariaDB**:

| Setting | Value |
|---|---|
| Service Name | `phpipam-db` |
| MYSQL_DATABASE | `phpipam` |
| MYSQL_USER | `phpipam` |
| MYSQL_PASSWORD | *(buat password kuat)* |
| MYSQL_ROOT_PASSWORD | *(buat password kuat)* |

Catat **internal hostname** DB-nya, biasanya: `phpipam-db` atau sesuai nama service.

### Langkah 3 — Import Database Schema

Setelah DB running, masuk ke terminal MariaDB di EasyPanel dan jalankan:

```sql
-- Import schema awal phpipam
SOURCE /path/to/db/SCHEMA.sql;
```

Atau upload `db/SCHEMA.sql` via phpMyAdmin jika tersedia.

> **Alternatif:** Biarkan kosong, phpipam punya wizard installer di `/install/` yang bisa import schema otomatis.

### Langkah 4 — Buat Service phpipam (App)

Di EasyPanel, buat **App** baru → pilih **"Build from Git"** atau **"Dockerfile"**:

| Setting | Value |
|---|---|
| Service Name | `phpipam` |
| Port | `80` |
| Build Method | Dockerfile |

### Langkah 5 — Set Environment Variables

Tambahkan environment variables berikut di EasyPanel:

```env
# Path base (sesuaikan jika phpipam tidak di root domain)
IPAM_BASE=/

# Koneksi Database (sesuaikan dengan nama service DB kamu)
IPAM_DATABASE_HOST=phpipam-db
IPAM_DATABASE_USER=phpipam
IPAM_DATABASE_PASS=password_kamu
IPAM_DATABASE_NAME=phpipam
IPAM_DATABASE_PORT=3306

# WAJIB true di EasyPanel (karena pakai Traefik reverse proxy)
IPAM_TRUST_X_FORWARDED=true

# Set false dulu saat pertama install, set true setelah selesai
IPAM_DISABLE_INSTALLER=false

# Debug: false untuk production
IPAM_DEBUG=false

# Cookie setting
COOKIE_SAMESITE=Lax
```

### Langkah 6 — Set Domain & Deploy

1. Tambahkan domain di EasyPanel untuk service phpipam
2. Klik **Deploy**
3. Tunggu build selesai

### Langkah 7 — Setup Wizard

Buka browser ke domain kamu, akses: `https://domain-kamu/install/`

Ikuti wizard:
1. Pilih **"Automatic"** untuk install database otomatis
2. Masukkan kredensial DB sesuai env vars di atas
3. Buat akun admin
4. Selesai!

### Langkah 8 — Nonaktifkan Installer

Setelah setup selesai, **wajib** ubah env var:
```env
IPAM_DISABLE_INSTALLER=true
```
Lalu redeploy service.

---

## Testing Lokal (Docker Compose)

```bash
# Clone/extract source phpipam-master ini
cd phpipam-master

# Build & jalankan
docker compose up -d --build

# Akses di browser
open http://localhost:8080

# Lihat logs
docker compose logs -f phpipam

# Stop
docker compose down
```

---

## Troubleshooting

### App tidak bisa konek ke DB
- Pastikan `IPAM_DATABASE_HOST` sama dengan nama service DB di EasyPanel
- Cek apakah kedua service ada di network yang sama di EasyPanel

### Error 500 saat akses
- Aktifkan `IPAM_DEBUG=true` sementara, lihat error di logs
- Cek permission: jalankan `chown -R www-data:www-data /var/www/html` di terminal container

### Redirect loop / HTTPS issue
- Pastikan `IPAM_TRUST_X_FORWARDED=true`
- Pastikan `COOKIE_SAMESITE=Lax`

### Halaman install tidak muncul
- Pastikan `IPAM_DISABLE_INSTALLER=false`
- Akses langsung ke `/install/`

---

## Catatan Keamanan

- Setelah install selesai, set `IPAM_DISABLE_INSTALLER=true`
- Ganti semua password default
- Aktifkan HTTPS di EasyPanel (otomatis via Let's Encrypt)

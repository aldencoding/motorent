# MotoRent

Aplikasi rental motor sederhana (tugas kuliah).

```
Flutter Mobile App  ->  REST API (Laravel + Sanctum)  ->  MySQL
```

Role: **customer** dan **admin**. Tanpa payment gateway, GPS, chat, maupun notifikasi.

```
motorent/
  backend/   Laravel REST API
  mobile/    Flutter app (Provider, Dio, SharedPreferences)
```

## Kebutuhan

- PHP 8.3+ (ekstensi `pdo_mysql`, `mbstring`, `openssl`) dan Composer
- MySQL 8
- Flutter SDK (stable) + Android emulator / HP Android

## 1. Menjalankan Backend

```bash
cd backend
composer install
cp .env.example .env
php artisan key:generate
```

Buat database kosong bernama `motorent`, lalu sesuaikan `DB_HOST`, `DB_PORT`, `DB_USERNAME`,
`DB_PASSWORD` di `backend/.env` (default: `127.0.0.1:3306`, user `root`, tanpa password;
Laragon pada beberapa instalasi memakai port `3307`).

```bash
php artisan migrate --seed
php artisan serve --host=0.0.0.0 --port=8000
```

Akun demo (dari seeder):

| Role     | Email                 | Password      |
|----------|-----------------------|---------------|
| Admin    | admin@motorent.com    | password123   |
| Customer | customer@motorent.com | password123   |

Seeder juga membuat 5 motor: Honda Beat, Honda Vario, Yamaha NMAX, Yamaha Aerox, Honda Scoopy.

Test backend:

```bash
php artisan test
```

(Test memakai SQLite in-memory sesuai `phpunit.xml`, tidak menyentuh database MySQL.)

## 2. Menjalankan Flutter

```bash
cd mobile
flutter pub get
flutter run
```

Base URL API ada di `lib/core/constants.dart` dan bisa diganti saat run:

- Emulator Android (default): `http://10.0.2.2:8000/api`
- HP fisik (satu Wi-Fi dengan komputer):

```bash
flutter run --dart-define=API_BASE_URL=http://IP_KOMPUTER:8000/api
```

Build & test:

```bash
flutter analyze
flutter test
flutter build apk --debug
```

Font Poppins diunduh `google_fonts` saat pertama kali dijalankan (butuh internet).

## Format Response API

```json
{ "success": true,  "message": "...", "data": {} }
{ "success": false, "message": "...", "errors": {} }
```

## Endpoint

| Method | Endpoint | Akses |
|--------|----------|-------|
| POST | `/api/auth/register` | Publik (selalu menjadi customer) |
| POST | `/api/auth/login` | Publik |
| POST | `/api/auth/logout` | Login |
| GET | `/api/motorcycles`, `/api/motorcycles/{plate_number}` | Login (customer hanya melihat `is_active=true`) |
| POST/PUT/DELETE | `/api/motorcycles[/{plate_number}]` | Admin |
| POST | `/api/bookings` | Customer |
| GET | `/api/bookings/my` | Customer |
| GET | `/api/bookings/{booking_code}` | Customer (miliknya) / Admin |
| PATCH | `/api/bookings/{booking_code}/cancel` | Customer (miliknya, status pending) |
| GET | `/api/admin/dashboard` | Admin |
| GET | `/api/admin/bookings` | Admin |
| PATCH | `/api/admin/bookings/{booking_code}/approve` / `reject` / `complete` | Admin |
| GET | `/api/admin/customers` | Admin |

Body `POST /api/bookings`: `plate_number`, `start_date`, `end_date`.

Primary key tabel (tanpa kolom `id` bila ada kolom unik): `users.email`, `motorcycles.plate_number`, `bookings.booking_code`. Foreign key: `bookings.user_email`, `bookings.plate_number`. Plat nomor tidak dapat diubah setelah motor dibuat. Pengecualian: tabel bawaan Sanctum `personal_access_tokens` tetap memakai `id` karena Sanctum mencari token lewat id.

Autentikasi: header `Authorization: Bearer <token>` (Laravel Sanctum).

## Aturan Bisnis Penting

- Durasi dan total harga **dihitung backend** (`BookingService`); nilai dari Flutter diabaikan.
- Durasi inklusif: 5 Nov s/d 7 Nov = 3 hari. Tanggal mulai harus hari ini atau setelahnya;
  tanggal selesai tidak boleh sebelum tanggal mulai.
- Konflik tanggal dicek saat booking dibuat dan saat approve; booking **approved** tidak boleh
  overlap untuk motor yang sama (pengecekan di dalam transaksi dengan `lockForUpdate`).
- Status booking: `pending`, `approved`, `rejected`, `cancelled`, `completed`.
  Admin: pending -> approved/rejected, approved -> completed. Customer: pending -> cancelled.
- Menghapus motor yang sudah punya booking hanya menonaktifkan (`is_active=false`).
- Endpoint admin dilindungi middleware `role:admin` (customer mendapat 403).

## Struktur Flutter (`mobile/lib`)

```
core/        konstanta, tema, formatter, ApiException
models/      User, Motorcycle, Booking, DashboardStats
services/    ApiClient (Dio) + service per fitur (tanpa UI)
providers/   state management (ChangeNotifier)
screens/     auth/, customer/, admin/
widgets/     komponen UI yang dipakai ulang
```

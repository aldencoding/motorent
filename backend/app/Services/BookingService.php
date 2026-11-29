<?php

namespace App\Services;

use App\Models\Booking;
use App\Models\Motorcycle;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

/**
 * Semua aturan bisnis booking ada di sini.
 * Durasi dan total harga SELALU dihitung di backend.
 */
class BookingService
{
    /** $termsVersion = versi S&K yang disetujui penyewa (sudah divalidasi controller). */
    public function create(User $user, string $plateNumber, string $startDate, string $endDate, string $termsVersion): Booking
    {
        return DB::transaction(function () use ($user, $plateNumber, $startDate, $endDate, $termsVersion) {
            // Kunci baris motor agar dua request bersamaan tidak membuat booking bentrok.
            $motorcycle = Motorcycle::where('is_active', true)->lockForUpdate()->find($plateNumber);

            if (! $motorcycle) {
                abort(404, 'Motor tidak ditemukan.');
            }
            if ($motorcycle->status !== Motorcycle::STATUS_AVAILABLE) {
                abort(422, 'Motor sedang tidak tersedia untuk disewa.');
            }
            if ($this->hasApprovedConflict($motorcycle->plate_number, $startDate, $endDate)) {
                abort(409, 'Motor sudah dibooking pada tanggal tersebut.');
            }

            // Durasi dihitung inklusif: 5 Nov - 5 Nov = 1 hari, 5 Nov - 7 Nov = 3 hari.
            $duration = Carbon::parse($startDate)->diffInDays(Carbon::parse($endDate)) + 1;
            $pricePerDay = $motorcycle->price_per_day;

            return Booking::create([
                'booking_code' => 'MR-'.now()->format('ymd').'-'.Str::upper(Str::random(5)),
                'user_email' => $user->email,
                'plate_number' => $motorcycle->plate_number,
                'start_date' => $startDate,
                'end_date' => $endDate,
                'duration' => $duration,
                'price_per_day' => $pricePerDay,
                'total_price' => bcmul((string) $pricePerDay, (string) $duration, 2),
                'status' => Booking::STATUS_PENDING,
                'terms_accepted_at' => now(), // waktu server, bukan dari client
                'terms_version' => $termsVersion,
            ]);
        });
    }

    public function cancel(User $user, Booking $booking): Booking
    {
        // Customer hanya boleh membatalkan booking miliknya sendiri.
        if ($booking->user_email !== $user->email) {
            abort(403, 'Anda tidak berhak membatalkan booking ini.');
        }

        return $this->changeStatus($booking, [Booking::STATUS_PENDING], Booking::STATUS_CANCELLED,
            'Hanya booking berstatus pending yang dapat dibatalkan.');
    }

    public function approve(Booking $booking): Booking
    {
        return DB::transaction(function () use ($booking) {
            Motorcycle::lockForUpdate()->find($booking->plate_number);
            $booking->refresh();

            if ($booking->status !== Booking::STATUS_PENDING) {
                abort(422, 'Hanya booking pending yang dapat di-approve.');
            }
            if ($this->hasApprovedConflict($booking->plate_number, $booking->start_date->toDateString(),
                $booking->end_date->toDateString(), $booking->booking_code)) {
                abort(409, 'Tidak dapat approve: bentrok dengan booking approved lain.');
            }

            $booking->update(['status' => Booking::STATUS_APPROVED]);

            return $booking;
        });
    }

    public function reject(Booking $booking): Booking
    {
        return $this->changeStatus($booking, [Booking::STATUS_PENDING], Booking::STATUS_REJECTED,
            'Hanya booking pending yang dapat di-reject.');
    }

    public function complete(Booking $booking): Booking
    {
        return $this->changeStatus($booking, [Booking::STATUS_APPROVED], Booking::STATUS_COMPLETED,
            'Hanya booking approved yang dapat diselesaikan.');
    }

    private function changeStatus(Booking $booking, array $allowedFrom, string $newStatus, string $errorMessage): Booking
    {
        return DB::transaction(function () use ($booking, $allowedFrom, $newStatus, $errorMessage) {
            $booking = Booking::lockForUpdate()->findOrFail($booking->booking_code);

            if (! in_array($booking->status, $allowedFrom, true)) {
                abort(422, $errorMessage);
            }

            $booking->update(['status' => $newStatus]);

            return $booking;
        });
    }

    // Aturan bentrok tanggal ada di Booking::scopeApprovedOverlapping.
    private function hasApprovedConflict(string $plateNumber, string $startDate, string $endDate, ?string $exceptBookingCode = null): bool
    {
        return Booking::where('plate_number', $plateNumber)
            ->approvedOverlapping($startDate, $endDate)
            ->when($exceptBookingCode, fn ($q) => $q->where('booking_code', '!=', $exceptBookingCode))
            ->exists();
    }
}

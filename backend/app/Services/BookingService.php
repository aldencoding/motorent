<?php

namespace App\Services;

use App\Models\Booking;
use App\Models\Motorcycle;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use RuntimeException;

/**
 * Semua aturan bisnis booking ada di sini.
 * Durasi dan total harga SELALU dihitung di backend.
 */
class BookingService
{
    public function __construct(private PaymentService $payments, private MidtransClient $midtrans)
    {
    }

    /** $termsVersion = versi S&K yang disetujui penyewa (sudah divalidasi controller). */
    public function create(User $user, string $plateNumber, string $startDate, string $endDate, string $termsVersion): Booking
    {
        if (! $user->isVerified()) {
            abort(403, 'Akun belum terverifikasi. Lengkapi dokumen dan tunggu persetujuan admin.');
        }
        // Tanpa Server Key booking tidak bisa dibayar, jadi jangan sampai tanggalnya terkunci.
        if (! $this->midtrans->isConfigured()) {
            abort(503, 'Pembayaran belum dikonfigurasi di server.');
        }
        // Lepaskan dulu tanggal yang dikunci booking lewat batas bayar (memanggil Midtrans, di luar transaksi).
        $this->payments->expireOverdue(plateNumber: $plateNumber);

        return DB::transaction(function () use ($user, $plateNumber, $startDate, $endDate, $termsVersion) {
            // Kunci baris motor agar dua request bersamaan tidak membuat booking bentrok.
            $motorcycle = Motorcycle::where('is_active', true)->lockForUpdate()->find($plateNumber);

            if (! $motorcycle) {
                abort(404, 'Motor tidak ditemukan.');
            }
            if ($motorcycle->status !== Motorcycle::STATUS_AVAILABLE) {
                abort(422, 'Motor sedang tidak tersedia untuk disewa.');
            }
            if ($this->hasDateConflict($motorcycle->plate_number, $startDate, $endDate)) {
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
                'status' => Booking::STATUS_AWAITING_PAYMENT,
                'payment_expires_at' => now()->addMinutes((int) config('services.midtrans.payment_window_minutes')),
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

        if ($booking->status === Booking::STATUS_AWAITING_PAYMENT) {
            try {
                $this->payments->sync($booking); // jangan batalkan yang ternyata sudah dibayar
            } catch (RuntimeException $e) {
                // Tidak bisa dicek: tetap batalkan. Pembayaran yang menyusul akan ditandai perlu refund.
            }
        }

        $booking = $this->changeStatus($booking,
            [Booking::STATUS_PENDING, Booking::STATUS_AWAITING_PAYMENT], Booking::STATUS_CANCELLED,
            'Hanya booking yang belum dibayar yang dapat dibatalkan.');
        $this->payments->close($booking);

        return $booking;
    }

    public function approve(Booking $booking): Booking
    {
        return DB::transaction(function () use ($booking) {
            Motorcycle::lockForUpdate()->find($booking->plate_number);
            $booking->refresh();

            if ($booking->status !== Booking::STATUS_PENDING) {
                abort(422, 'Hanya booking pending yang dapat di-approve.');
            }
            if ($this->hasDateConflict($booking->plate_number, $booking->start_date->toDateString(),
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

    // Aturan bentrok tanggal ada di Booking::scopeBlockingOverlapping.
    private function hasDateConflict(string $plateNumber, string $startDate, string $endDate, ?string $exceptBookingCode = null): bool
    {
        return Booking::where('plate_number', $plateNumber)
            ->blockingOverlapping($startDate, $endDate)
            ->when($exceptBookingCode, fn ($q) => $q->where('booking_code', '!=', $exceptBookingCode))
            ->exists();
    }
}

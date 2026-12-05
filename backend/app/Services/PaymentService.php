<?php

namespace App\Services;

use App\Models\Booking;
use App\Models\Motorcycle;
use App\Models\Payment;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;
use RuntimeException;

/**
 * Aturan pembayaran. Status "lunas" hanya berasal dari Midtrans (API status atau
 * notifikasi bertanda tangan), tidak pernah dari aplikasi.
 */
class PaymentService
{
    public function __construct(private MidtransClient $midtrans)
    {
    }

    /** Membuat (atau memakai ulang) halaman bayar Snap untuk booking yang belum dibayar. */
    public function start(Booking $booking): Payment
    {
        $this->settleIfOverdue($booking);

        return DB::transaction(function () use ($booking) {
            // Dikunci agar dua request bersamaan tidak membuat dua transaksi.
            $booking = Booking::with(['motorcycle', 'user'])->lockForUpdate()->findOrFail($booking->booking_code);

            if ($booking->status !== Booking::STATUS_AWAITING_PAYMENT) {
                abort(422, 'Booking ini tidak sedang menunggu pembayaran.');
            }
            if ($booking->payment_expires_at->isPast()) {
                abort(422, 'Batas waktu pembayaran sudah habis.');
            }

            $payment = Payment::firstOrNew(['booking_code' => $booking->booking_code]);
            if ($payment->redirect_url) {
                return $payment;
            }

            $payment->amount = (int) round((float) $booking->total_price);
            $payment->status = Payment::STATUS_PENDING;

            try {
                $snap = $this->midtrans->createSnapTransaction($this->snapPayload($booking, $payment->amount));
            } catch (RuntimeException $e) {
                abort(502, 'Gagal menghubungi layanan pembayaran. Coba lagi.');
            }

            $payment->snap_token = $snap['token'];
            $payment->redirect_url = $snap['redirect_url'];
            $payment->save();

            return $payment;
        });
    }

    /** Tanyakan status terbaru ke Midtrans lalu terapkan. RuntimeException jika tidak bisa dicek. */
    public function sync(Booking $booking): void
    {
        $payment = $booking->payment()->first();
        if (! $payment) {
            return;
        }
        $data = $this->midtrans->status($booking->booking_code);
        if ($data) {
            $this->apply($payment, $data);
        }
    }

    /**
     * Menutup booking yang lewat batas bayar. Dipanggil saat data dibaca, jadi tidak butuh cron.
     * Jika Midtrans tidak bisa dicek, booking dibiarkan (tanggal tetap terkunci) dan dicoba lagi nanti.
     */
    public function expireOverdue(?string $plateNumber = null, ?string $userEmail = null): void
    {
        $overdue = Booking::where('status', Booking::STATUS_AWAITING_PAYMENT)
            ->where('payment_expires_at', '<=', now())
            ->when($plateNumber, fn ($q) => $q->where('plate_number', $plateNumber))
            ->when($userEmail, fn ($q) => $q->where('user_email', $userEmail))
            ->get();

        $gatewayDown = false;
        foreach ($overdue as $booking) {
            // Setelah sekali gagal, jangan menunggu timeout lagi untuk booking lain dalam request ini.
            if ($gatewayDown && $booking->payment()->exists()) {
                continue;
            }
            $gatewayDown = ! $this->settleIfOverdue($booking) || $gatewayDown;
        }
    }

    /** Menutup transaksi di Midtrans untuk booking yang dibatalkan/kedaluwarsa. */
    public function close(Booking $booking): void
    {
        $payment = $booking->payment()->first();
        if (! $payment || $payment->status === Payment::STATUS_PAID) {
            return;
        }
        $this->midtrans->expire($booking->booking_code);
        // Bersyarat: notifikasi lunas yang masuk bersamaan tidak boleh tertimpa.
        Payment::whereKey($payment->getKey())
            ->whereIn('status', [Payment::STATUS_PENDING, Payment::STATUS_FAILED])
            ->update(['status' => Payment::STATUS_EXPIRED]);
    }

    /** Terapkan data transaksi dari Midtrans. Aman dipanggil berulang atau tidak berurutan. */
    public function apply(Payment $payment, array $data): void
    {
        $orderId = (string) ($data['order_id'] ?? '');
        $amount = (int) round((float) ($data['gross_amount'] ?? 0));
        if ($orderId !== $payment->booking_code || $amount !== $payment->amount) {
            Log::warning('Data Midtrans tidak cocok dengan pembayaran.', ['order_id' => $orderId, 'amount' => $amount]);

            return;
        }

        $state = strtolower((string) ($data['transaction_status'] ?? ''));
        $fraud = strtolower((string) ($data['fraud_status'] ?? 'accept'));
        $isPaid = in_array($state, ['settlement', 'capture'], true) && $fraud === 'accept';

        DB::transaction(function () use ($payment, $data, $state, $isPaid) {
            // Urutan kunci sama dengan pembuatan booking: motor dulu, lalu booking.
            $plate = Booking::whereKey($payment->booking_code)->value('plate_number');
            Motorcycle::lockForUpdate()->find($plate);
            $booking = Booking::lockForUpdate()->findOrFail($payment->booking_code);
            $payment = Payment::lockForUpdate()->findOrFail($payment->getKey());

            if ($payment->status === Payment::STATUS_REFUNDED) {
                return;
            }
            if ($state === 'refund') {
                $payment->update(['status' => Payment::STATUS_REFUNDED]);
                if ($booking->status === Booking::STATUS_APPROVED) {
                    $booking->update(['status' => Booking::STATUS_CANCELLED]);
                }

                return;
            }
            if ($payment->status === Payment::STATUS_PAID) {
                return; // notifikasi lama (pending/expire) tidak membatalkan pembayaran lunas
            }

            if ($isPaid) {
                $payment->update([
                    'status' => Payment::STATUS_PAID,
                    'paid_at' => now(),
                    'payment_type' => Str::limit((string) ($data['payment_type'] ?? ''), 50, ''),
                    'transaction_id' => $data['transaction_id'] ?? null,
                ]);
                $this->approvePaid($booking);
            } elseif (in_array($state, ['expire', 'cancel'], true)) {
                $payment->update(['status' => Payment::STATUS_EXPIRED]);
                if ($booking->status === Booking::STATUS_AWAITING_PAYMENT) {
                    $booking->update(['status' => $state === 'expire'
                        ? Booking::STATUS_EXPIRED
                        : Booking::STATUS_CANCELLED]);
                }
            } elseif (in_array($state, ['deny', 'failure'], true)) {
                // Booking tetap menunggu: penyewa masih bisa mencoba metode lain.
                $payment->update(['status' => Payment::STATUS_FAILED]);
            }
        });
    }

    /**
     * Lunas = disetujui. Pembayaran yang terlambat tetap diterima jika booking hanya kedaluwarsa
     * dan tanggalnya masih kosong. Selain itu booking tidak diaktifkan (perlu refund manual).
     */
    private function approvePaid(Booking $booking): void
    {
        $stillFree = $booking->status === Booking::STATUS_EXPIRED
            && ! Booking::where('plate_number', $booking->plate_number)
                ->where('booking_code', '!=', $booking->booking_code)
                ->blockingOverlapping($booking->start_date->toDateString(), $booking->end_date->toDateString())
                ->exists();

        if ($booking->status === Booking::STATUS_AWAITING_PAYMENT || $stillFree) {
            $booking->update(['status' => Booking::STATUS_APPROVED]);
        } elseif ($booking->status !== Booking::STATUS_APPROVED) {
            Log::warning('Pembayaran diterima untuk booking tidak aktif, perlu refund.', [
                'booking_code' => $booking->booking_code, 'status' => $booking->status,
            ]);
        }
    }

    /** False hanya jika Midtrans tidak bisa dicek. */
    private function settleIfOverdue(Booking $booking): bool
    {
        $booking->refresh();
        if ($booking->status !== Booking::STATUS_AWAITING_PAYMENT || ! $booking->payment_expires_at->isPast()) {
            return true;
        }

        try {
            $this->sync($booking); // mungkin sudah dibayar tetapi notifikasinya belum sampai
        } catch (RuntimeException $e) {
            return false;
        }

        $expired = Booking::whereKey($booking->booking_code)
            ->where('status', Booking::STATUS_AWAITING_PAYMENT)
            ->update(['status' => Booking::STATUS_EXPIRED]);
        if ($expired) {
            $this->close($booking);
        }
        $booking->refresh();

        return true;
    }

    private function snapPayload(Booking $booking, int $amount): array
    {
        $minutesLeft = (int) ceil(now()->diffInSeconds($booking->payment_expires_at) / 60);

        return [
            'transaction_details' => ['order_id' => $booking->booking_code, 'gross_amount' => $amount],
            'item_details' => [[
                'id' => $booking->plate_number,
                'price' => $amount,
                'quantity' => 1,
                'name' => Str::limit("Sewa {$booking->motorcycle->name} {$booking->duration} hari", 50, ''),
            ]],
            'customer_details' => array_filter([
                'first_name' => $booking->user->name,
                'email' => $booking->user->email,
                'phone' => $booking->user->phone,
            ]),
            // Transaksi dan halaman Snap berakhir bersamaan dengan batas bayar booking (minimal 5 menit).
            'expiry' => [
                'start_time' => now()->format('Y-m-d H:i:s O'),
                'unit' => 'minutes',
                'duration' => max(5, $minutesLeft),
            ],
            'page_expiry' => ['unit' => 'minutes', 'duration' => max(5, $minutesLeft)],
        ];
    }
}

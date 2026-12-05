<?php

namespace App\Http\Controllers;

use App\Http\Responses\ApiResponse;
use App\Models\Booking;
use App\Models\Payment;
use App\Services\MidtransClient;
use App\Services\PaymentService;
use Illuminate\Http\Request;
use RuntimeException;

class PaymentController extends Controller
{
    public function __construct(private PaymentService $payments)
    {
    }

    // Mengembalikan tautan halaman bayar Snap.
    public function pay(Request $request, string $bookingCode)
    {
        $payment = $this->payments->start($this->ownBooking($request, $bookingCode));

        return ApiResponse::success(['redirect_url' => $payment->redirect_url]);
    }

    // Aplikasi meminta backend mengecek status ke Midtrans (berguna saat notifikasi tidak bisa masuk ke localhost).
    public function check(Request $request, string $bookingCode)
    {
        $booking = $this->ownBooking($request, $bookingCode);

        try {
            $this->payments->sync($booking);
        } catch (RuntimeException $e) {
            return ApiResponse::error('Status pembayaran belum bisa dicek. Coba lagi.', 502);
        }
        $this->payments->expireOverdue(userEmail: $booking->user_email);

        return ApiResponse::success($booking->fresh()->load(['motorcycle', 'payment']));
    }

    // Webhook Midtrans (tanpa login; keasliannya dibuktikan lewat signature_key).
    public function notification(Request $request, MidtransClient $midtrans)
    {
        $data = $request->all();
        if (! $midtrans->hasValidSignature($data)) {
            return ApiResponse::error('Signature tidak valid.', 403);
        }

        // Order tak dikenal (misal tombol tes di dashboard) tetap dijawab 200 agar tidak dikirim ulang.
        $payment = Payment::where('booking_code', $data['order_id'])->first();
        if ($payment) {
            $this->payments->apply($payment, $data);
        }

        return ApiResponse::success(null, 'OK');
    }

    private function ownBooking(Request $request, string $bookingCode): Booking
    {
        $booking = Booking::findOrFail($bookingCode);
        if ($booking->user_email !== $request->user()->email) {
            abort(403, 'Anda tidak berhak mengakses pembayaran ini.');
        }

        return $booking;
    }
}

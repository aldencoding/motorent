<?php

namespace App\Http\Controllers;

use App\Http\Responses\ApiResponse;
use App\Models\Booking;
use App\Services\BookingService;
use App\Services\PaymentService;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class BookingController extends Controller
{
    public function __construct(private BookingService $bookings, private PaymentService $payments)
    {
    }

    // Hanya menerima plat nomor, tanggal & persetujuan S&K. Durasi/harga/status diabaikan walau dikirim client.
    public function store(Request $request)
    {
        // "Hari ini" mengikuti zona waktu usaha (WIB), bukan UTC.
        $today = now(config('app.business_timezone'))->toDateString();

        $data = $request->validate([
            'plate_number' => 'required|string|max:20',
            'start_date' => 'required|date_format:Y-m-d|after_or_equal:'.$today,
            'end_date' => 'required|date_format:Y-m-d|after_or_equal:start_date',
            'terms_accepted' => 'accepted',
            'terms_version' => ['required', 'string', Rule::in([config('terms.version')])],
        ], [
            'start_date.after_or_equal' => 'Tanggal mulai tidak boleh sebelum hari ini.',
            'terms_accepted.accepted' => 'Anda harus menyetujui Syarat & Ketentuan.',
            'terms_version.required' => 'Anda harus menyetujui Syarat & Ketentuan.',
            'terms_version.in' => 'Syarat & Ketentuan sudah diperbarui. Baca dan setujui lagi.',
        ]);

        $booking = $this->bookings->create(
            $request->user(), $data['plate_number'], $data['start_date'], $data['end_date'], $data['terms_version'],
        );

        return ApiResponse::success($booking->load(['motorcycle', 'payment']),
            'Booking berhasil dibuat, selesaikan pembayaran.', 201);
    }

    public function my(Request $request)
    {
        $this->payments->expireOverdue(userEmail: $request->user()->email);

        $list = Booking::with(['motorcycle', 'payment'])
            ->where('user_email', $request->user()->email)
            ->latest()
            ->get();

        return ApiResponse::success($list);
    }

    public function show(Request $request, string $bookingCode)
    {
        $booking = Booking::with(['motorcycle', 'user', 'payment'])->findOrFail($bookingCode);
        $user = $request->user();

        // Customer hanya boleh melihat booking miliknya.
        if (! $user->isAdmin() && $booking->user_email !== $user->email) {
            return ApiResponse::error('Anda tidak berhak melihat booking ini.', 403);
        }

        if ($booking->status === Booking::STATUS_AWAITING_PAYMENT) {
            $this->payments->expireOverdue(userEmail: $booking->user_email);
            $booking->refresh();
        }

        return ApiResponse::success($booking);
    }

    public function cancel(Request $request, string $bookingCode)
    {
        $booking = Booking::findOrFail($bookingCode);
        $booking = $this->bookings->cancel($request->user(), $booking);

        return ApiResponse::success($booking->load(['motorcycle', 'payment']), 'Booking berhasil dibatalkan.');
    }
}

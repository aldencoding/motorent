<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Booking;
use App\Services\BookingService;
use Illuminate\Http\Request;

class AdminBookingController extends Controller
{
    public function __construct(private BookingService $bookings)
    {
    }

    public function index(Request $request)
    {
        $list = Booking::with(['motorcycle', 'user'])
            ->when($request->query('status'), fn ($q, $status) => $q->where('status', $status))
            ->latest()
            ->get();

        return ApiResponse::success($list);
    }

    public function approve(string $bookingCode)
    {
        $booking = $this->bookings->approve(Booking::findOrFail($bookingCode));

        return ApiResponse::success($booking->load(['motorcycle', 'user']), 'Booking di-approve.');
    }

    public function reject(string $bookingCode)
    {
        $booking = $this->bookings->reject(Booking::findOrFail($bookingCode));

        return ApiResponse::success($booking->load(['motorcycle', 'user']), 'Booking di-reject.');
    }

    public function complete(string $bookingCode)
    {
        $booking = $this->bookings->complete(Booking::findOrFail($bookingCode));

        return ApiResponse::success($booking->load(['motorcycle', 'user']), 'Booking diselesaikan.');
    }
}

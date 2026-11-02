<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Booking;
use App\Models\Motorcycle;

class DashboardController extends Controller
{
    public function index()
    {
        return ApiResponse::success([
            'total_motorcycles' => Motorcycle::count(),
            'available_motorcycles' => Motorcycle::where('is_active', true)
                ->where('status', Motorcycle::STATUS_AVAILABLE)->count(),
            'pending_bookings' => Booking::where('status', Booking::STATUS_PENDING)->count(),
            'active_bookings' => Booking::where('status', Booking::STATUS_APPROVED)->count(),
        ]);
    }
}

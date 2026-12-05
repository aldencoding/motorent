<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Services\DashboardService;
use App\Services\PaymentService;

class DashboardController extends Controller
{
    public function index(PaymentService $payments, DashboardService $dashboard)
    {
        $payments->expireOverdue();

        return ApiResponse::success($dashboard->summary());
    }
}

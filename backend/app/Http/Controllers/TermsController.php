<?php

namespace App\Http\Controllers;

use App\Http\Responses\ApiResponse;

class TermsController extends Controller
{
    // Syarat & Ketentuan terbaru, ditampilkan sebelum penyewa membuat pesanan.
    public function show()
    {
        return ApiResponse::success(config('terms'));
    }
}

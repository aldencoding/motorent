<?php

use App\Http\Controllers\Admin\AdminBookingController;
use App\Http\Controllers\Admin\CustomerController;
use App\Http\Controllers\Admin\DashboardController;
use App\Http\Controllers\Admin\VerificationController;
use App\Http\Controllers\AuthController;
use App\Http\Controllers\BookingController;
use App\Http\Controllers\DocumentController;
use App\Http\Controllers\MotorcycleController;
use App\Http\Controllers\PaymentController;
use App\Http\Controllers\TermsController;
use Illuminate\Support\Facades\Route;

// Publik
Route::post('/auth/register', [AuthController::class, 'register'])->middleware('throttle:10,1');
Route::post('/auth/login', [AuthController::class, 'login'])->middleware('throttle:10,1');

// Webhook Midtrans: tanpa login, diverifikasi lewat signature_key.
Route::post('/payments/midtrans/notification', [PaymentController::class, 'notification']);

// Harus login (customer & admin)
// Primary key: motorcycles = plate_number, bookings = booking_code.
Route::middleware('auth:sanctum')->group(function () {
    Route::post('/auth/logout', [AuthController::class, 'logout']);
    Route::get('/auth/me', [AuthController::class, 'me']);

    Route::get('/motorcycles', [MotorcycleController::class, 'index']);
    Route::get('/motorcycles/{plateNumber}', [MotorcycleController::class, 'show']);

    Route::get('/terms', [TermsController::class, 'show']);

    // Customer
    Route::middleware('role:customer')->group(function () {
        Route::get('/documents', [DocumentController::class, 'index']);
        Route::post('/documents', [DocumentController::class, 'store'])->middleware('throttle:30,1');
        Route::post('/documents/submit', [DocumentController::class, 'submit']);
        Route::get('/documents/{type}', [DocumentController::class, 'show']);

        Route::post('/bookings', [BookingController::class, 'store']);
        Route::get('/bookings/my', [BookingController::class, 'my']);
        Route::patch('/bookings/{bookingCode}/cancel', [BookingController::class, 'cancel']);
        Route::post('/bookings/{bookingCode}/pay', [PaymentController::class, 'pay']);
        Route::post('/bookings/{bookingCode}/payment/check', [PaymentController::class, 'check']);
    });

    // Detail booking: customer (milik sendiri) atau admin
    Route::get('/bookings/{bookingCode}', [BookingController::class, 'show']);

    // Admin saja
    Route::middleware('role:admin')->group(function () {
        Route::post('/motorcycles', [MotorcycleController::class, 'store']);
        Route::put('/motorcycles/{plateNumber}', [MotorcycleController::class, 'update']);
        Route::delete('/motorcycles/{plateNumber}', [MotorcycleController::class, 'destroy']);

        Route::prefix('admin')->group(function () {
            Route::get('/dashboard', [DashboardController::class, 'index']);
            Route::get('/bookings', [AdminBookingController::class, 'index']);
            Route::patch('/bookings/{bookingCode}/approve', [AdminBookingController::class, 'approve']);
            Route::patch('/bookings/{bookingCode}/reject', [AdminBookingController::class, 'reject']);
            Route::patch('/bookings/{bookingCode}/complete', [AdminBookingController::class, 'complete']);
            Route::get('/customers', [CustomerController::class, 'index']);
            Route::get('/customers/{email}/documents', [VerificationController::class, 'show']);
            Route::get('/customers/{email}/documents/{type}', [VerificationController::class, 'file']);
            Route::patch('/customers/{email}/verify', [VerificationController::class, 'approve']);
            Route::patch('/customers/{email}/reject', [VerificationController::class, 'reject']);
        });
    });
});

<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('bookings', function (Blueprint $table) {
            // Batas bayar untuk booking berstatus awaiting_payment.
            $table->timestamp('payment_expires_at')->nullable()->after('terms_version');
        });

        // Satu booking = satu pembayaran. order_id di Midtrans = booking_code.
        Schema::create('payments', function (Blueprint $table) {
            $table->id();
            $table->string('booking_code', 30)->unique();
            $table->foreign('booking_code')->references('booking_code')->on('bookings')->cascadeOnDelete();
            $table->unsignedBigInteger('amount'); // rupiah bulat, sama dengan gross_amount
            // pending | paid | failed | expired | refunded
            $table->string('status', 20)->default('pending');
            $table->string('snap_token')->nullable();
            $table->string('redirect_url')->nullable();
            $table->string('payment_type', 50)->nullable();
            $table->string('transaction_id', 100)->nullable();
            $table->timestamp('paid_at')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('payments');
        Schema::table('bookings', function (Blueprint $table) {
            $table->dropColumn('payment_expires_at');
        });
    }
};

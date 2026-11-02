<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('bookings', function (Blueprint $table) {
            $table->string('booking_code', 30)->primary();
            $table->string('user_email');
            $table->foreign('user_email')->references('email')->on('users')->restrictOnDelete();
            $table->string('plate_number', 20);
            $table->foreign('plate_number')->references('plate_number')->on('motorcycles')->restrictOnDelete();
            $table->date('start_date');
            $table->date('end_date');
            $table->unsignedInteger('duration'); // jumlah hari, dihitung backend
            $table->decimal('price_per_day', 12, 2); // snapshot harga saat booking
            $table->decimal('total_price', 12, 2);
            // pending | approved | rejected | cancelled | completed
            $table->string('status', 20)->default('pending');
            $table->timestamps();

            $table->index(['plate_number', 'status', 'start_date', 'end_date']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('bookings');
    }
};

<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            // incomplete (pendaftar baru, wajib unggah) | unverified (akun lama) | pending | verified | rejected
            $table->string('verification_status', 20)->default('unverified')->after('role');
            $table->string('verification_note', 500)->nullable()->after('verification_status');
            $table->timestamp('documents_consent_at')->nullable()->after('verification_note');
            $table->timestamp('verified_at')->nullable()->after('documents_consent_at');
        });

        Schema::create('user_documents', function (Blueprint $table) {
            $table->id();
            $table->string('user_email');
            $table->foreign('user_email')->references('email')->on('users')->cascadeOnDelete();
            $table->string('type', 20); // ktp | selfie | kk | npwp
            $table->string('path'); // file terenkripsi di disk privat 'documents'
            $table->timestamps();
            $table->unique(['user_email', 'type']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('user_documents');
        Schema::table('users', function (Blueprint $table) {
            $table->dropColumn(['verification_status', 'verification_note', 'documents_consent_at', 'verified_at']);
        });
    }
};

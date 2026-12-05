<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Laravel\Sanctum\HasApiTokens;

#[Fillable(['name', 'email', 'password', 'phone', 'address'])]
#[Hidden(['password', 'remember_token'])]
class User extends Authenticatable
{
    use HasApiTokens;

    protected $primaryKey = 'email';
    public $incrementing = false;
    protected $keyType = 'string';

    public const ROLE_CUSTOMER = 'customer';
    public const ROLE_ADMIN = 'admin';

    public const VERIFICATION_INCOMPLETE = 'incomplete'; // pendaftar baru, wajib unggah dokumen
    public const VERIFICATION_UNVERIFIED = 'unverified'; // akun lama, diminta saat mau memesan
    public const VERIFICATION_PENDING = 'pending';
    public const VERIFICATION_VERIFIED = 'verified';
    public const VERIFICATION_REJECTED = 'rejected';

    // 'role' dan status verifikasi sengaja tidak masuk Fillable agar user tidak bisa mengisinya sendiri.
    protected function casts(): array
    {
        return [
            'password' => 'hashed', // password otomatis di-hash
            'documents_consent_at' => 'datetime',
            'verified_at' => 'datetime',
        ];
    }

    public function isAdmin(): bool
    {
        return $this->role === self::ROLE_ADMIN;
    }

    public function isVerified(): bool
    {
        return $this->verification_status === self::VERIFICATION_VERIFIED;
    }

    public function documents(): HasMany
    {
        return $this->hasMany(UserDocument::class, 'user_email', 'email');
    }

    public function bookings(): HasMany
    {
        return $this->hasMany(Booking::class, 'user_email', 'email');
    }
}

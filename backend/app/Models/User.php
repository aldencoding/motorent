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

    // 'role' sengaja tidak masuk Fillable agar user tidak bisa mengisi role sendiri.
    protected function casts(): array
    {
        return [
            'password' => 'hashed', // password otomatis di-hash
        ];
    }

    public function isAdmin(): bool
    {
        return $this->role === self::ROLE_ADMIN;
    }

    public function bookings(): HasMany
    {
        return $this->hasMany(Booking::class, 'user_email', 'email');
    }
}

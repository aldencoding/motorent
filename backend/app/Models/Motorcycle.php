<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable([
    'name', 'brand', 'model', 'category', 'year', 'plate_number',
    'price_per_day', 'description', 'image_url', 'status', 'is_active',
])]
class Motorcycle extends Model
{
    protected $primaryKey = 'plate_number';
    public $incrementing = false;
    protected $keyType = 'string';

    public const STATUS_AVAILABLE = 'available';
    public const STATUS_UNAVAILABLE = 'unavailable';
    public const STATUS_MAINTENANCE = 'maintenance';

    public const STATUSES = [self::STATUS_AVAILABLE, self::STATUS_UNAVAILABLE, self::STATUS_MAINTENANCE];

    /** Satu motor satu kategori. Daftar yang sama ada di aplikasi (MotorcycleCategory). */
    public const CATEGORIES = ['matic', 'bebek', 'sport', 'adventure', 'moge'];

    protected function casts(): array
    {
        return [
            'year' => 'integer',
            'price_per_day' => 'decimal:2',
            'is_active' => 'boolean',
        ];
    }

    public function bookings(): HasMany
    {
        return $this->hasMany(Booking::class, 'plate_number', 'plate_number');
    }
}

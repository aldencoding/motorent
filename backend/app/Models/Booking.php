<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable([
    'booking_code', 'user_email', 'plate_number', 'start_date', 'end_date',
    'duration', 'price_per_day', 'total_price', 'status',
    'terms_accepted_at', 'terms_version',
])]
class Booking extends Model
{
    protected $primaryKey = 'booking_code';
    public $incrementing = false;
    protected $keyType = 'string';

    public const STATUS_PENDING = 'pending';
    public const STATUS_APPROVED = 'approved';
    public const STATUS_REJECTED = 'rejected';
    public const STATUS_CANCELLED = 'cancelled';
    public const STATUS_COMPLETED = 'completed';

    protected function casts(): array
    {
        return [
            'start_date' => 'date:Y-m-d',
            'end_date' => 'date:Y-m-d',
            'duration' => 'integer',
            'price_per_day' => 'decimal:2',
            'total_price' => 'decimal:2',
            'terms_accepted_at' => 'datetime',
        ];
    }

    /**
     * Booking approved yang bentrok dengan rentang tanggal (tanggal akhir ikut dihitung sebagai hari sewa):
     * start_lama <= end_baru DAN end_lama >= start_baru.
     */
    public function scopeApprovedOverlapping(Builder $query, string $startDate, string $endDate): Builder
    {
        return $query->where('status', self::STATUS_APPROVED)
            ->whereDate('start_date', '<=', $endDate)
            ->whereDate('end_date', '>=', $startDate);
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class, 'user_email', 'email');
    }

    public function motorcycle(): BelongsTo
    {
        return $this->belongsTo(Motorcycle::class, 'plate_number', 'plate_number');
    }
}

<?php

namespace App\Services;

use App\Models\Booking;
use App\Models\Motorcycle;
use App\Models\Payment;
use App\Models\User;
use Carbon\CarbonImmutable;
use Illuminate\Support\Collection;

/**
 * Ringkasan untuk dashboard admin.
 * "Hari ini" dan pengelompokan pendapatan memakai zona waktu usaha (database tetap UTC).
 */
class DashboardService
{
    private const INACTIVE_BOOKING = [Booking::STATUS_CANCELLED, Booking::STATUS_EXPIRED, Booking::STATUS_REJECTED];

    public function summary(): array
    {
        $now = CarbonImmutable::now(config('app.business_timezone'));
        $today = $now->toDateString();

        // Disetujui, sudah mulai, dan belum ditandai selesai = motornya sedang dibawa (termasuk yang terlambat).
        $rentedPlates = $this->approved()->whereDate('start_date', '<=', $today)
            ->pluck('plate_number')->unique();
        $motorcycles = Motorcycle::all();
        $fleet = $this->fleet($motorcycles, $rentedPlates);

        $payments = $this->earnings($now->startOfMonth()->subMonthNoOverflow(), $now->subDays(6)->startOfDay());

        return [
            'today' => $today,

            // Angka ringkas (dipertahankan untuk aplikasi versi lama).
            'total_motorcycles' => $motorcycles->count(),
            'available_motorcycles' => $fleet['ready'],
            'pending_bookings' => Booking::where('status', Booking::STATUS_PENDING)->count(),
            'unpaid_bookings' => Booking::where('status', Booking::STATUS_AWAITING_PAYMENT)->count(),
            'active_bookings' => $this->approved()->count(),

            'action' => [
                'overdue_returns' => $this->approved()->whereDate('end_date', '<', $today)->count(),
                'pickups_today' => $this->approved()->whereDate('start_date', $today)->count(),
                'returns_today' => $this->approved()->whereDate('end_date', $today)->count(),
                'pending_verifications' => User::where('role', User::ROLE_CUSTOMER)
                    ->where('verification_status', User::VERIFICATION_PENDING)->count(),
                'needs_refund' => Payment::where('status', Payment::STATUS_PAID)
                    ->whereHas('booking', fn ($q) => $q->whereIn('status', self::INACTIVE_BOOKING))->count(),
            ],
            'revenue' => $this->revenue($payments, $now),
            'fleet' => $fleet,
            'categories' => collect(Motorcycle::CATEGORIES)->map(fn (string $category) => [
                'category' => $category,
                'total' => $motorcycles->where('category', $category)->count(),
                'rented' => $motorcycles->where('category', $category)
                    ->whereIn('plate_number', $rentedPlates->all())->count(),
            ])->all(),
            'top_motorcycles' => $this->topMotorcycles($payments, $motorcycles, $now),
            'recent_bookings' => Booking::with(['motorcycle', 'user', 'payment'])
                ->latest()->limit(5)->get(),
        ];
    }

    private function approved()
    {
        return Booking::where('status', Booking::STATUS_APPROVED);
    }

    /** Tiap motor masuk tepat satu kelompok, jadi jumlahnya sama dengan total. */
    private function fleet(Collection $motorcycles, Collection $rentedPlates): array
    {
        $groups = $motorcycles->countBy(fn (Motorcycle $m) => match (true) {
            $rentedPlates->contains($m->plate_number) => 'rented',
            ! $m->is_active => 'inactive',
            $m->status === Motorcycle::STATUS_MAINTENANCE => 'maintenance',
            $m->status === Motorcycle::STATUS_UNAVAILABLE => 'unavailable',
            default => 'ready',
        });

        return collect(['rented', 'ready', 'maintenance', 'unavailable', 'inactive'])
            ->mapWithKeys(fn (string $key) => [$key => $groups->get($key, 0)])->all();
    }

    /**
     * Pembayaran lunas untuk pesanan yang sah. Refund dan pembayaran yang masih perlu
     * dikembalikan (pesanan batal/kedaluwarsa/ditolak) tidak dihitung sebagai pendapatan.
     */
    private function earnings(CarbonImmutable ...$since): Collection
    {
        return Payment::with('booking')
            ->where('status', Payment::STATUS_PAID)
            ->where('paid_at', '>=', min($since)->utc())
            ->whereHas('booking', fn ($q) => $q->whereIn('status', [Booking::STATUS_APPROVED, Booking::STATUS_COMPLETED]))
            ->get();
    }

    private function revenue(Collection $payments, CarbonImmutable $now): array
    {
        $local = fn (Payment $p) => $p->paid_at->copy()->setTimezone($now->getTimezone());
        $byDay = $payments->groupBy(fn (Payment $p) => $local($p)->toDateString())->map->sum('amount');
        $byMonth = $payments->groupBy(fn (Payment $p) => $local($p)->format('Y-m'))->map->sum('amount');

        return [
            'today' => $byDay->get($now->toDateString(), 0),
            'this_month' => $byMonth->get($now->format('Y-m'), 0),
            'last_month' => $byMonth->get($now->startOfMonth()->subMonthNoOverflow()->format('Y-m'), 0),
            'last_7_days' => collect(range(6, 0))->map(function (int $ago) use ($now, $byDay) {
                $date = $now->subDays($ago)->toDateString();

                return ['date' => $date, 'total' => $byDay->get($date, 0)];
            })->all(),
        ];
    }

    /** Lima motor dengan penyewaan lunas terbanyak bulan ini. */
    private function topMotorcycles(Collection $payments, Collection $motorcycles, CarbonImmutable $now): array
    {
        return $payments
            ->filter(fn (Payment $p) => $p->paid_at->copy()->setTimezone($now->getTimezone())->isSameMonth($now, true))
            ->groupBy(fn (Payment $p) => $p->booking->plate_number)
            ->map(fn (Collection $group, string $plate) => [
                'plate_number' => $plate,
                'name' => $motorcycles->firstWhere('plate_number', $plate)?->name ?? $plate,
                'bookings' => $group->count(),
                'revenue' => $group->sum('amount'),
            ])
            ->sortBy([['bookings', 'desc'], ['revenue', 'desc']])
            ->take(5)->values()->all();
    }
}

<?php

namespace Tests\Feature;

use App\Models\Booking;
use App\Models\Motorcycle;
use App\Models\Payment;
use App\Models\User;
use Database\Seeders\CategorySampleSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class AdminDashboardTest extends TestCase
{
    use RefreshDatabase;

    private User $admin;

    private User $customer;

    protected function setUp(): void
    {
        parent::setUp();
        Http::preventStrayRequests();
        // 5 Des 18:00 UTC = 6 Des 01:00 WIB: "hari ini" bagi usaha adalah 6 Desember.
        Carbon::setTestNow(Carbon::parse('2026-12-05 18:00:00', 'UTC'));

        $this->admin = $this->makeUser('admin', 'a@test.com');
        $this->customer = $this->makeUser('customer', 'c@test.com');
    }

    private function makeUser(string $role, string $email): User
    {
        $user = User::create(['name' => $role, 'email' => $email, 'password' => 'password123']);
        $user->role = $role;
        $user->save();

        return $user;
    }

    private function motor(string $plate, array $override = []): Motorcycle
    {
        return Motorcycle::create(array_merge([
            'name' => "Motor $plate", 'brand' => 'Honda', 'model' => 'X', 'year' => 2022, 'category' => 'matic',
            'plate_number' => $plate, 'price_per_day' => 100000, 'status' => 'available', 'is_active' => true,
        ], $override));
    }

    private function booking(string $code, string $plate, string $start, string $end, string $status): Booking
    {
        return Booking::create([
            'booking_code' => $code, 'user_email' => $this->customer->email, 'plate_number' => $plate,
            'start_date' => $start, 'end_date' => $end, 'duration' => 1, 'price_per_day' => 100000,
            'total_price' => 100000, 'status' => $status, 'payment_expires_at' => now()->addHour(),
        ]);
    }

    private function paid(string $code, int $amount, string $paidAtUtc): void
    {
        Payment::create(['booking_code' => $code, 'amount' => $amount, 'status' => 'paid', 'paid_at' => $paidAtUtc]);
    }

    public function test_dashboard_summary(): void
    {
        $this->motor('SEWA');
        $this->motor('TELAT', ['category' => 'bebek']);
        $this->motor('SIAP', ['category' => 'sport']);
        $this->motor('SERVIS', ['status' => 'maintenance']);
        $this->motor('MATI', ['is_active' => false]);

        $this->booking('AKTIF', 'SEWA', '2026-12-06', '2026-12-08', 'approved');   // diambil hari ini
        $this->booking('TELAT', 'TELAT', '2026-12-01', '2026-12-04', 'approved');  // belum diselesaikan
        $this->booking('NANTI', 'SIAP', '2026-12-20', '2026-12-21', 'approved');   // belum mulai
        $this->booking('SELESAI', 'SIAP', '2026-11-01', '2026-11-02', 'completed');
        $this->booking('BATAL', 'SIAP', '2026-12-10', '2026-12-10', 'cancelled');
        $this->booking('BAYAR', 'SIAP', '2026-12-30', '2026-12-30', 'awaiting_payment');

        $this->paid('AKTIF', 300000, '2026-12-05 17:30:00');   // 6 Des 00:30 WIB -> hari ini
        $this->paid('NANTI', 200000, '2026-12-05 10:00:00');   // 5 Des WIB
        $this->paid('TELAT', 100000, '2026-11-30 18:00:00');   // 1 Des 01:00 WIB -> bulan ini
        $this->paid('SELESAI', 500000, '2026-11-01 03:00:00'); // bulan lalu
        $this->paid('BATAL', 999000, '2026-12-05 17:45:00');   // perlu refund, bukan pendapatan

        $this->actingAs($this->admin, 'sanctum');
        $data = $this->getJson('/api/admin/dashboard')->assertOk()->json('data');

        $this->assertSame('2026-12-06', $data['today']);
        $this->assertSame(
            ['overdue_returns' => 1, 'pickups_today' => 1, 'returns_today' => 0, 'pending_verifications' => 0, 'needs_refund' => 1],
            $data['action'],
        );
        $this->assertSame(
            ['rented' => 2, 'ready' => 1, 'maintenance' => 1, 'unavailable' => 0, 'inactive' => 1],
            $data['fleet'],
        );
        $this->assertSame(1, $data['available_motorcycles']);
        $this->assertSame(1, $data['unpaid_bookings']);

        $this->assertSame(300000, $data['revenue']['today']);
        $this->assertSame(600000, $data['revenue']['this_month']);
        $this->assertSame(500000, $data['revenue']['last_month']);
        $this->assertCount(7, $data['revenue']['last_7_days']);
        $this->assertSame(['date' => '2026-11-30', 'total' => 0], $data['revenue']['last_7_days'][0]);
        $this->assertSame(['date' => '2026-12-06', 'total' => 300000], $data['revenue']['last_7_days'][6]);

        $categories = collect($data['categories'])->keyBy('category');
        $this->assertSame(['category' => 'matic', 'total' => 3, 'rented' => 1], $categories['matic']);
        $this->assertSame(['category' => 'bebek', 'total' => 1, 'rented' => 1], $categories['bebek']);
        $this->assertSame(['category' => 'moge', 'total' => 0, 'rented' => 0], $categories['moge']);

        $this->assertSame('SEWA', $data['top_motorcycles'][0]['plate_number']);
        $this->assertCount(3, $data['top_motorcycles']);
        $this->assertCount(5, $data['recent_bookings']);
        $this->assertArrayNotHasKey('redirect_url', $data['recent_bookings'][0]['payment'] ?? []);
    }

    public function test_empty_dashboard(): void
    {
        $this->actingAs($this->admin, 'sanctum');
        $this->getJson('/api/admin/dashboard')->assertOk()
            ->assertJsonPath('data.revenue.this_month', 0)
            ->assertJsonPath('data.fleet.ready', 0)
            ->assertJsonPath('data.top_motorcycles', []);
    }

    public function test_motorcycle_category_is_validated(): void
    {
        $this->actingAs($this->admin, 'sanctum');
        $body = [
            'name' => 'CBR', 'brand' => 'Honda', 'model' => 'CBR', 'year' => 2023,
            'plate_number' => 'B 9 CAT', 'price_per_day' => 200000, 'status' => 'available',
        ];

        $this->postJson('/api/motorcycles', $body + ['category' => 'truk'])->assertStatus(422)
            ->assertJsonStructure(['errors' => ['category']]);
        $this->postJson('/api/motorcycles', $body + ['category' => 'sport'])->assertCreated()
            ->assertJsonPath('data.category', 'sport');
        $this->putJson('/api/motorcycles/'.rawurlencode('B 9 CAT'), $body + ['category' => 'moge'])->assertOk()
            ->assertJsonPath('data.category', 'moge');
    }

    public function test_sample_seeder_only_adds_missing_motorcycles(): void
    {
        $this->motor('B 2001 MTR', ['name' => 'Punya saya', 'category' => 'matic']);

        $this->seed(CategorySampleSeeder::class);
        $this->seed(CategorySampleSeeder::class);

        $this->assertSame(5, Motorcycle::count());
        $this->assertSame('Punya saya', Motorcycle::find('B 2001 MTR')->name);
        $this->assertSame(1, Motorcycle::where('category', 'moge')->count());
    }
}

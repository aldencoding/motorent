<?php

namespace Tests\Feature;

use App\Models\Booking;
use App\Models\Motorcycle;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class MotoRentApiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        // Tidak ada panggilan jaringan sungguhan: Midtrans dipalsukan.
        config(['services.midtrans.server_key' => 'test-server-key']);
        Http::preventStrayRequests();
        Http::fake(['api.sandbox.midtrans.com/*' => Http::response(['status_code' => '404'])]);
    }

    /** Booking lama (sebelum ada pembayaran) yang masih menunggu keputusan admin. */
    private function makeLegacyPending(string $code): void
    {
        Booking::whereKey($code)->update(['status' => Booking::STATUS_PENDING, 'payment_expires_at' => null]);
    }

    private function makeUser(string $role, string $email): User
    {
        $user = User::create(['name' => ucfirst($role), 'email' => $email, 'password' => 'password123']);
        $user->role = $role;
        $user->verification_status = 'verified';
        $user->save();

        return $user;
    }

    private function makeMotor(array $override = []): Motorcycle
    {
        return Motorcycle::create(array_merge([
            'name' => 'Honda Beat', 'brand' => 'Honda', 'model' => 'Beat', 'year' => 2022,
            'plate_number' => 'B 1 TEST'.rand(100, 999), 'price_per_day' => 80000,
            'status' => 'available', 'is_active' => true,
        ], $override));
    }

    private function dates(int $startPlus, int $endPlus): array
    {
        $today = now(config('app.business_timezone'));

        return [
            'start_date' => $today->copy()->addDays($startPlus)->toDateString(),
            'end_date' => $today->copy()->addDays($endPlus)->toDateString(),
        ];
    }

    private function bookingData(int $startPlus, int $endPlus, array $override): array
    {
        return array_merge($this->dates($startPlus, $endPlus), [
            'terms_accepted' => true, 'terms_version' => config('terms.version'),
        ], $override);
    }

    public function test_register_and_login(): void
    {
        $this->postJson('/api/auth/register', [
            'name' => 'Budi', 'email' => 'budi@test.com', 'password' => 'password123',
            'password_confirmation' => 'password123', 'role' => 'admin',
        ])->assertCreated()->assertJsonPath('success', true)->assertJsonPath('data.user.role', 'customer')
            ->assertJsonPath('data.user.verification_status', 'incomplete');

        $this->postJson('/api/auth/login', ['email' => 'budi@test.com', 'password' => 'password123'])
            ->assertOk()->assertJsonStructure(['data' => ['token']]);

        $this->postJson('/api/auth/login', ['email' => 'budi@test.com', 'password' => 'salah'])
            ->assertStatus(401)->assertJsonPath('success', false);

        $this->assertNotSame('password123', User::first()->password);
    }

    public function test_validation_error_format(): void
    {
        $this->postJson('/api/auth/register', [])->assertStatus(422)
            ->assertJsonPath('success', false)->assertJsonStructure(['errors' => ['email']]);
    }

    public function test_customer_cannot_access_admin_endpoints(): void
    {
        $customer = $this->makeUser('customer', 'c@test.com');
        $this->actingAs($customer, 'sanctum');

        foreach (['/api/admin/dashboard', '/api/admin/bookings', '/api/admin/customers'] as $url) {
            $this->getJson($url)->assertForbidden();
        }
        $this->postJson('/api/motorcycles', [])->assertForbidden();
        $this->patchJson('/api/admin/bookings/1/approve')->assertForbidden();
    }

    public function test_guest_gets_401(): void
    {
        $this->getJson('/api/motorcycles')->assertUnauthorized()->assertJsonPath('success', false);
    }

    public function test_customer_only_sees_active_motorcycles(): void
    {
        $this->makeMotor(['plate_number' => 'A 1']);
        $this->makeMotor(['plate_number' => 'A 2', 'is_active' => false]);

        $this->actingAs($this->makeUser('customer', 'c@test.com'), 'sanctum');
        $this->getJson('/api/motorcycles')->assertOk()->assertJsonCount(1, 'data');
    }

    public function test_booking_price_is_calculated_by_backend(): void
    {
        $motor = $this->makeMotor();
        $this->actingAs($this->makeUser('customer', 'c@test.com'), 'sanctum');

        $this->postJson('/api/bookings', $this->bookingData(1, 3, [
            'plate_number' => $motor->plate_number, 'total_price' => 1, 'duration' => 99, 'status' => 'approved',
        ]))->assertCreated()
            ->assertJsonPath('data.duration', 3)
            ->assertJsonPath('data.total_price', '240000.00')
            ->assertJsonPath('data.status', 'awaiting_payment');
    }

    public function test_booking_date_validation(): void
    {
        $motor = $this->makeMotor();
        $this->actingAs($this->makeUser('customer', 'c@test.com'), 'sanctum');

        $this->postJson('/api/bookings', $this->bookingData(-1, 2, ['plate_number' => $motor->plate_number]))
            ->assertStatus(422)->assertJsonStructure(['errors' => ['start_date']]);
        $this->postJson('/api/bookings', $this->bookingData(3, 2, ['plate_number' => $motor->plate_number]))
            ->assertStatus(422)->assertJsonStructure(['errors' => ['end_date']]);
        $this->postJson('/api/bookings', $this->bookingData(0, 0, ['plate_number' => $motor->plate_number]))
            ->assertCreated()->assertJsonPath('data.duration', 1);
    }

    public function test_booking_today_follows_business_timezone(): void
    {
        // 5 Des 18:00 UTC = 6 Des 01:00 WIB.
        $this->travelTo(Carbon::parse('2026-12-05 18:00:00', 'UTC'));
        $motor = $this->makeMotor();
        $this->actingAs($this->makeUser('customer', 'c@test.com'), 'sanctum');
        $book = fn (string $date) => $this->postJson('/api/bookings', $this->bookingData(0, 0, [
            'plate_number' => $motor->plate_number, 'start_date' => $date, 'end_date' => $date,
        ]));

        // 5 Des masih "hari ini" menurut UTC, tetapi sudah kemarin di WIB.
        $book('2026-12-05')->assertStatus(422)->assertJsonStructure(['errors' => ['start_date']]);
        $book('2026-12-06')->assertCreated();
    }

    public function test_approved_bookings_cannot_overlap(): void
    {
        $motor = $this->makeMotor();
        $admin = $this->makeUser('admin', 'a@test.com');
        $c1 = $this->makeUser('customer', 'c1@test.com');
        $c2 = $this->makeUser('customer', 'c2@test.com');

        $this->actingAs($c1, 'sanctum');
        $b1 = $this->postJson('/api/bookings', $this->bookingData(1, 3, ['plate_number' => $motor->plate_number]))->json('data.booking_code');
        $this->makeLegacyPending($b1);
        $this->actingAs($c2, 'sanctum');
        $b2 = $this->postJson('/api/bookings', $this->bookingData(3, 5, ['plate_number' => $motor->plate_number]))->json('data.booking_code');

        $this->makeLegacyPending($b2);

        $this->actingAs($admin, 'sanctum');
        $this->patchJson("/api/admin/bookings/$b1/approve")->assertOk();
        $this->patchJson("/api/admin/bookings/$b2/approve")->assertStatus(409);

        // Setelah approved, booking baru yang bentrok ditolak saat dibuat.
        $this->actingAs($c2, 'sanctum');
        $this->postJson('/api/bookings', $this->bookingData(2, 2, ['plate_number' => $motor->plate_number]))->assertStatus(409);
        // Tanggal tidak bentrok boleh.
        $this->postJson('/api/bookings', $this->bookingData(4, 6, ['plate_number' => $motor->plate_number]))->assertCreated();
    }

    public function test_motorcycle_list_marks_booked_dates(): void
    {
        $booked = $this->makeMotor(['plate_number' => 'A 1', 'name' => 'A']);
        $this->makeMotor(['plate_number' => 'A 2', 'name' => 'B']);
        $customer = $this->makeUser('customer', 'c@test.com');

        $this->actingAs($customer, 'sanctum');
        $code = $this->postJson('/api/bookings', $this->bookingData(2, 4, ['plate_number' => $booked->plate_number]))->json('data.booking_code');
        $url = fn (int $from, int $to) => '/api/motorcycles?'.http_build_query($this->dates($from, $to));

        // Menunggu pembayaran sudah mengunci tanggal, booking batal tidak.
        $this->getJson($url(2, 4))->assertOk()->assertJsonPath('data.0.is_booked', true);
        Booking::find($code)->update(['status' => Booking::STATUS_CANCELLED]);
        $this->getJson($url(2, 4))->assertJsonPath('data.0.is_booked', false);

        Booking::find($code)->update(['status' => Booking::STATUS_APPROVED]);

        // Bentrok di tepi rentang (hari terakhir sewa) ikut dihitung.
        $this->getJson($url(4, 6))->assertJsonPath('data.0.is_booked', true)->assertJsonPath('data.1.is_booked', false);
        $this->getJson($url(1, 2))->assertJsonPath('data.0.is_booked', true);
        $this->getJson($url(5, 6))->assertJsonPath('data.0.is_booked', false);

        // Tanpa tanggal, respons tetap seperti semula.
        $this->getJson('/api/motorcycles')->assertOk()->assertJsonMissingPath('data.0.is_booked');
        $this->getJson('/api/motorcycles?start_date='.now()->toDateString())->assertStatus(422);
    }

    public function test_booking_requires_accepting_latest_terms(): void
    {
        $motor = $this->makeMotor();
        $this->actingAs($this->makeUser('customer', 'c@test.com'), 'sanctum');
        $plate = ['plate_number' => $motor->plate_number];

        $this->getJson('/api/terms')->assertOk()
            ->assertJsonPath('data.version', config('terms.version'))
            ->assertJsonStructure(['data' => ['sections' => [['title', 'body']]]]);

        // Tanpa persetujuan, ditolak, atau versi lama: booking tidak dibuat.
        $this->postJson('/api/bookings', array_merge($this->dates(1, 2), $plate))
            ->assertStatus(422)->assertJsonStructure(['errors' => ['terms_accepted', 'terms_version']]);
        $this->postJson('/api/bookings', $this->bookingData(1, 2, $plate + ['terms_accepted' => false]))
            ->assertStatus(422)->assertJsonStructure(['errors' => ['terms_accepted']]);
        $this->postJson('/api/bookings', $this->bookingData(1, 2, $plate + ['terms_version' => '0.9']))
            ->assertStatus(422)->assertJsonStructure(['errors' => ['terms_version']]);
        $this->assertSame(0, Booking::count());

        // Waktu persetujuan diisi server, nilai dari client diabaikan.
        $this->freezeSecond();
        $code = $this->postJson('/api/bookings', $this->bookingData(1, 2, $plate + ['terms_accepted_at' => '2000-01-01']))
            ->assertCreated()->assertJsonPath('data.terms_version', config('terms.version'))->json('data.booking_code');
        $this->assertTrue(now()->equalTo(Booking::find($code)->terms_accepted_at));
    }

    public function test_cancel_rules(): void
    {
        $motor = $this->makeMotor();
        $owner = $this->makeUser('customer', 'c1@test.com');
        $other = $this->makeUser('customer', 'c2@test.com');
        $admin = $this->makeUser('admin', 'a@test.com');

        $this->actingAs($owner, 'sanctum');
        $id = $this->postJson('/api/bookings', $this->bookingData(1, 2, ['plate_number' => $motor->plate_number]))->json('data.booking_code');

        $this->actingAs($other, 'sanctum');
        $this->patchJson("/api/bookings/$id/cancel")->assertForbidden();
        $this->getJson("/api/bookings/$id")->assertForbidden();

        $this->actingAs($admin, 'sanctum');
        $this->patchJson("/api/bookings/$id/cancel")->assertForbidden(); // admin tidak lewat endpoint customer

        $this->actingAs($owner, 'sanctum');
        $this->patchJson("/api/bookings/$id/cancel")->assertOk()->assertJsonPath('data.status', 'cancelled');
        $this->patchJson("/api/bookings/$id/cancel")->assertStatus(422);
    }

    public function test_admin_approve_reject_complete_flow(): void
    {
        $motor = $this->makeMotor();
        $customer = $this->makeUser('customer', 'c@test.com');
        $admin = $this->makeUser('admin', 'a@test.com');

        $this->actingAs($customer, 'sanctum');
        $b1 = $this->postJson('/api/bookings', $this->bookingData(1, 2, ['plate_number' => $motor->plate_number]))->json('data.booking_code');
        $b2 = $this->postJson('/api/bookings', $this->bookingData(5, 6, ['plate_number' => $motor->plate_number]))->json('data.booking_code');

        $this->actingAs($admin, 'sanctum');
        $this->patchJson("/api/admin/bookings/$b1/approve")->assertStatus(422); // belum dibayar
        $this->getJson('/api/admin/dashboard')->assertJsonPath('data.unpaid_bookings', 2);
        $this->makeLegacyPending($b1);
        $this->makeLegacyPending($b2);
        $this->patchJson("/api/admin/bookings/$b1/complete")->assertStatus(422); // belum approved
        $this->patchJson("/api/admin/bookings/$b1/approve")->assertOk()->assertJsonPath('data.status', 'approved');
        $this->patchJson("/api/admin/bookings/$b1/complete")->assertOk()->assertJsonPath('data.status', 'completed');
        $this->patchJson("/api/admin/bookings/$b2/reject")->assertOk()->assertJsonPath('data.status', 'rejected');
        $this->patchJson("/api/admin/bookings/$b2/approve")->assertStatus(422);

        $this->getJson('/api/admin/dashboard')->assertOk()
            ->assertJsonPath('data.total_motorcycles', 1)->assertJsonPath('data.pending_bookings', 0);
        $this->getJson('/api/admin/customers')->assertOk()->assertJsonCount(1, 'data');
    }

    public function test_delete_motorcycle_with_booking_deactivates_instead(): void
    {
        $withBooking = $this->makeMotor(['plate_number' => 'X 1']);
        $without = $this->makeMotor(['plate_number' => 'X 2']);
        $customer = $this->makeUser('customer', 'c@test.com');
        $admin = $this->makeUser('admin', 'a@test.com');

        $this->actingAs($customer, 'sanctum');
        $this->postJson('/api/bookings', $this->bookingData(1, 2, ['plate_number' => $withBooking->plate_number]))->assertCreated();

        $this->actingAs($admin, 'sanctum');
        $this->deleteJson('/api/motorcycles/'.rawurlencode($withBooking->plate_number))->assertOk();
        $this->deleteJson('/api/motorcycles/'.rawurlencode($without->plate_number))->assertOk();

        $this->assertFalse($withBooking->fresh()->is_active);
        $this->assertNull(Motorcycle::find($without->plate_number));
        $this->assertSame(1, Booking::count());
    }

    public function test_admin_motorcycle_crud_validation(): void
    {
        $this->actingAs($this->makeUser('admin', 'a@test.com'), 'sanctum');

        $this->postJson('/api/motorcycles', [])->assertStatus(422);

        $plate = $this->postJson('/api/motorcycles', [
            'name' => 'Vespa', 'brand' => 'Piaggio', 'model' => 'Primavera', 'year' => 2021,
            'plate_number' => 'D 9 VES', 'price_per_day' => 200000, 'status' => 'available',
        ])->assertCreated()->json('data.plate_number');

        // plate_number duplikat ditolak
        $this->postJson('/api/motorcycles', [
            'name' => 'Vespa 2', 'brand' => 'Piaggio', 'model' => 'Primavera', 'year' => 2021,
            'plate_number' => 'D 9 VES', 'price_per_day' => 1, 'status' => 'available',
        ])->assertStatus(422);

        // plate_number (primary key) tidak berubah walau dikirim saat edit
        $this->putJson('/api/motorcycles/'.rawurlencode($plate), [
            'name' => 'Vespa', 'brand' => 'Piaggio', 'model' => 'Primavera', 'year' => 2021,
            'plate_number' => 'Z 1 ZZZ', 'price_per_day' => 210000, 'status' => 'maintenance',
        ])->assertOk()->assertJsonPath('data.status', 'maintenance')->assertJsonPath('data.plate_number', 'D 9 VES');
    }
}

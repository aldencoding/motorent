<?php

namespace Tests\Feature;

use App\Models\Booking;
use App\Models\Motorcycle;
use App\Models\Payment;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class PaymentTest extends TestCase
{
    use RefreshDatabase;

    private const KEY = 'test-server-key';

    private User $customer;

    private Motorcycle $motor;

    /** Jawaban palsu endpoint status Midtrans; null = transaksi belum ada. */
    private ?array $gatewayStatus = null;

    private bool $gatewayDown = false;

    protected function setUp(): void
    {
        parent::setUp();

        config(['services.midtrans.server_key' => self::KEY]);
        Http::preventStrayRequests();
        Http::fake(function (Request $request) {
            if ($this->gatewayDown) {
                return Http::response([], 500);
            }
            if (str_ends_with($request->url(), '/snap/v1/transactions')) {
                return Http::response(['token' => 'tok', 'redirect_url' => 'https://app.sandbox.midtrans.com/snap/v3/redirection/tok'], 201);
            }
            if (str_ends_with($request->url(), '/status')) {
                return Http::response($this->gatewayStatus ?? ['status_code' => '404']);
            }

            return Http::response(['status_code' => '407']);
        });

        $this->customer = $this->makeUser('c@test.com');
        $this->motor = Motorcycle::create([
            'name' => 'Honda Beat', 'brand' => 'Honda', 'model' => 'Beat', 'year' => 2022,
            'plate_number' => 'B 1 PAY', 'price_per_day' => 80000, 'status' => 'available', 'is_active' => true,
        ]);
    }

    private function makeUser(string $email): User
    {
        $user = User::create(['name' => 'Penyewa', 'email' => $email, 'password' => 'password123']);
        $user->forceFill(['verification_status' => 'verified'])->save();

        return $user->fresh();
    }

    private function book(?User $user = null): \Illuminate\Testing\TestResponse
    {
        $this->actingAs($user ?? $this->customer, 'sanctum');

        return $this->postJson('/api/bookings', [
            'plate_number' => $this->motor->plate_number,
            'start_date' => now()->addDays(3)->toDateString(),
            'end_date' => now()->addDays(4)->toDateString(),
            'terms_accepted' => true,
            'terms_version' => config('terms.version'),
        ]);
    }

    /** Booking yang halaman bayarnya sudah dibuat. */
    private function bookAndPay(): string
    {
        $code = $this->book()->assertCreated()->json('data.booking_code');
        $this->postJson("/api/bookings/$code/pay")->assertOk();

        return $code;
    }

    private function gatewayData(string $code, string $state, array $override = []): array
    {
        $data = array_merge([
            'order_id' => $code, 'status_code' => '200', 'gross_amount' => '160000.00',
            'transaction_status' => $state, 'payment_type' => 'bank_transfer', 'transaction_id' => 'trx-1',
        ], $override);
        $data['signature_key'] ??= hash('sha512', $data['order_id'].$data['status_code'].$data['gross_amount'].self::KEY);

        return $data;
    }

    private function notify(array $data): \Illuminate\Testing\TestResponse
    {
        return $this->postJson('/api/payments/midtrans/notification', $data);
    }

    public function test_pay_creates_one_snap_transaction_with_backend_amount(): void
    {
        $code = $this->book()->assertCreated()->assertJsonPath('data.status', 'awaiting_payment')->json('data.booking_code');

        $this->postJson("/api/bookings/$code/pay", ['amount' => 1])->assertOk()
            ->assertJsonPath('data.redirect_url', 'https://app.sandbox.midtrans.com/snap/v3/redirection/tok');
        $this->postJson("/api/bookings/$code/pay")->assertOk(); // dipakai ulang

        Http::assertSentCount(1);
        Http::assertSent(fn (Request $r) => $r['transaction_details'] === ['order_id' => $code, 'gross_amount' => 160000]
            && $r['item_details'][0]['price'] === 160000
            && $r->hasHeader('Authorization', 'Basic '.base64_encode(self::KEY.':')));

        // Tautan bayar tidak ikut bocor lewat data booking.
        $this->getJson("/api/bookings/$code")->assertJsonPath('data.payment.status', 'pending')
            ->assertJsonMissingPath('data.payment.redirect_url')->assertJsonMissingPath('data.payment.snap_token');
    }

    public function test_only_owner_can_pay(): void
    {
        $code = $this->book()->json('data.booking_code');

        $this->actingAs($this->makeUser('lain@test.com'), 'sanctum');
        $this->postJson("/api/bookings/$code/pay")->assertForbidden();
        $this->postJson("/api/bookings/$code/payment/check")->assertForbidden();
    }

    public function test_booking_refused_when_gateway_not_configured(): void
    {
        config(['services.midtrans.server_key' => null]);

        $this->book()->assertStatus(503);
        $this->assertSame(0, Booking::count());
    }

    public function test_gateway_error_on_pay_keeps_booking_awaiting(): void
    {
        $code = $this->book()->json('data.booking_code');
        $this->gatewayDown = true;

        $this->postJson("/api/bookings/$code/pay")->assertStatus(502);
        $this->assertSame('awaiting_payment', Booking::find($code)->status);
        $this->assertSame(0, Payment::count());
    }

    public function test_signed_settlement_notification_approves_booking(): void
    {
        $code = $this->bookAndPay();

        $this->notify($this->gatewayData($code, 'settlement'))->assertOk();
        $this->assertSame('approved', Booking::find($code)->status);
        $this->assertSame('paid', Payment::first()->status);
        $this->assertNotNull(Payment::first()->paid_at);

        // Notifikasi lama yang datang belakangan tidak membatalkan.
        $this->notify($this->gatewayData($code, 'expire'))->assertOk();
        $this->assertSame('approved', Booking::find($code)->status);
        $this->assertSame('paid', Payment::first()->status);
    }

    public function test_forged_or_mismatched_notifications_are_rejected(): void
    {
        $code = $this->bookAndPay();

        $this->notify($this->gatewayData($code, 'settlement', ['signature_key' => 'palsu']))->assertForbidden();
        $this->notify(['order_id' => $code, 'transaction_status' => 'settlement'])->assertForbidden();
        // Signature benar tetapi nominal tidak sama dengan tagihan.
        $this->notify($this->gatewayData($code, 'settlement', ['gross_amount' => '1000.00']))->assertOk();
        // Kartu yang masih ditahan pemeriksaan fraud belum dianggap lunas.
        $this->notify($this->gatewayData($code, 'capture', ['fraud_status' => 'challenge']))->assertOk();

        $this->assertSame('awaiting_payment', Booking::find($code)->status);
        $this->assertSame('pending', Payment::first()->status);
    }

    public function test_denied_payment_can_be_retried(): void
    {
        $code = $this->bookAndPay();

        $this->notify($this->gatewayData($code, 'deny'))->assertOk();
        $this->assertSame('awaiting_payment', Booking::find($code)->status);

        $this->notify($this->gatewayData($code, 'capture', ['fraud_status' => 'accept']))->assertOk();
        $this->assertSame('approved', Booking::find($code)->status);
    }

    public function test_check_endpoint_reads_status_from_gateway(): void
    {
        $code = $this->bookAndPay();

        $this->postJson("/api/bookings/$code/payment/check")->assertOk()->assertJsonPath('data.status', 'awaiting_payment');

        $this->gatewayStatus = $this->gatewayData($code, 'settlement');
        $this->postJson("/api/bookings/$code/payment/check")->assertOk()
            ->assertJsonPath('data.status', 'approved')->assertJsonPath('data.payment.status', 'paid');
    }

    public function test_unpaid_booking_expires_and_frees_the_dates(): void
    {
        $code = $this->bookAndPay();
        $other = $this->makeUser('lain@test.com');

        $this->book($other)->assertStatus(409); // tanggal terkunci selama menunggu bayar

        $this->travel(61)->minutes();
        $this->book($other)->assertCreated();

        $this->assertSame('expired', Booking::find($code)->status);
        $this->assertSame('expired', Payment::where('booking_code', $code)->value('status'));
        $this->actingAs($this->customer, 'sanctum');
        $this->postJson("/api/bookings/$code/pay")->assertStatus(422);
    }

    public function test_overdue_booking_paid_without_notification_is_approved_not_expired(): void
    {
        $code = $this->bookAndPay();
        $this->gatewayStatus = $this->gatewayData($code, 'settlement');
        $this->travel(61)->minutes();

        $this->book($this->makeUser('lain@test.com'))->assertStatus(409);
        $this->assertSame('approved', Booking::find($code)->status);
    }

    public function test_overdue_booking_stays_locked_while_gateway_is_unreachable(): void
    {
        $code = $this->bookAndPay();
        $this->gatewayDown = true;
        $this->travel(61)->minutes();

        $this->book($this->makeUser('lain@test.com'))->assertStatus(409);
        $this->assertSame('awaiting_payment', Booking::find($code)->status);
    }

    public function test_late_payment_is_accepted_only_if_dates_are_still_free(): void
    {
        $first = $this->bookAndPay();
        $this->travel(61)->minutes();
        $this->getJson('/api/bookings/my')->assertJsonPath('data.0.status', 'expired');

        // Tanggal masih kosong: diterima.
        $this->notify($this->gatewayData($first, 'settlement'))->assertOk();
        $this->assertSame('approved', Booking::find($first)->status);
    }

    public function test_late_payment_after_dates_taken_needs_refund(): void
    {
        $first = $this->bookAndPay();
        $this->travel(61)->minutes();
        $this->book($this->makeUser('lain@test.com'))->assertCreated();

        $this->notify($this->gatewayData($first, 'settlement'))->assertOk();
        $this->assertSame('expired', Booking::find($first)->status);
        $this->assertSame('paid', Payment::where('booking_code', $first)->value('status'));
    }

    public function test_cancel_unpaid_booking_closes_transaction(): void
    {
        $code = $this->bookAndPay();

        $this->patchJson("/api/bookings/$code/cancel")->assertOk()->assertJsonPath('data.status', 'cancelled');
        Http::assertSent(fn (Request $r) => str_ends_with($r->url(), "/$code/expire"));
        $this->assertSame('expired', Payment::first()->status);

        // Dibayar setelah dibatalkan: booking tetap batal (perlu refund).
        $this->notify($this->gatewayData($code, 'settlement'))->assertOk();
        $this->assertSame('cancelled', Booking::find($code)->status);
        $this->assertSame('paid', Payment::first()->status);
    }

    public function test_cannot_cancel_booking_that_is_already_paid(): void
    {
        $code = $this->bookAndPay();
        $this->gatewayStatus = $this->gatewayData($code, 'settlement');

        $this->patchJson("/api/bookings/$code/cancel")->assertStatus(422);
        $this->assertSame('approved', Booking::find($code)->status);
    }

    public function test_full_refund_cancels_approved_booking(): void
    {
        $code = $this->bookAndPay();
        $this->notify($this->gatewayData($code, 'settlement'));

        $this->notify($this->gatewayData($code, 'refund'))->assertOk();
        $this->assertSame('cancelled', Booking::find($code)->status);
        $this->assertSame('refunded', Payment::first()->status);
    }
}

<?php

namespace Tests\Feature;

use App\Models\Motorcycle;
use App\Models\User;
use App\Models\UserDocument;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class IdentityVerificationTest extends TestCase
{
    use RefreshDatabase;

    private User $customer;

    private User $admin;

    protected function setUp(): void
    {
        parent::setUp();
        Storage::fake('documents');
        config(['services.midtrans.server_key' => 'test-server-key']);

        $this->customer = $this->makeUser('customer', 'budi@test.com', 'incomplete');
        $this->admin = $this->makeUser('admin', 'admin@test.com', 'unverified');
    }

    private function makeUser(string $role, string $email, string $status): User
    {
        $user = User::create(['name' => $role, 'email' => $email, 'password' => 'password123']);
        $user->forceFill(['role' => $role, 'verification_status' => $status])->save();

        return $user->fresh();
    }

    private function upload(string $type, ?UploadedFile $file = null)
    {
        $this->actingAs($this->customer->fresh(), 'sanctum');

        return $this->post('/api/documents', [
            'type' => $type, 'file' => $file ?? UploadedFile::fake()->image('foto.png', 60, 40),
        ], ['Accept' => 'application/json']);
    }

    private function submit()
    {
        $this->actingAs($this->customer->fresh(), 'sanctum');

        return $this->postJson('/api/documents/submit', ['consent' => true]);
    }

    private function asAdmin(): self
    {
        $this->actingAs($this->admin, 'sanctum');

        return $this;
    }

    private function book()
    {
        Motorcycle::firstOrCreate(['plate_number' => 'B 1 DOC'], [
            'name' => 'Beat', 'brand' => 'Honda', 'model' => 'Beat', 'year' => 2022,
            'price_per_day' => 80000, 'status' => 'available', 'is_active' => true,
        ]);
        $this->actingAs($this->customer->fresh(), 'sanctum');
        $date = now('Asia/Jakarta')->addDays(2)->toDateString();

        return $this->postJson('/api/bookings', [
            'plate_number' => 'B 1 DOC', 'start_date' => $date, 'end_date' => $date,
            'terms_accepted' => true, 'terms_version' => config('terms.version'),
        ]);
    }

    private function completeAndSubmit(): void
    {
        foreach (UserDocument::REQUIRED_TYPES as $type) {
            $this->upload($type)->assertOk();
        }
        $this->submit()->assertOk()->assertJsonPath('data.user.verification_status', 'pending');
    }

    public function test_full_verification_flow(): void
    {
        $this->book()->assertForbidden();

        $this->upload('ktp')->assertOk();
        $this->submit()->assertStatus(422); // belum lengkap
        $this->completeAndSubmit(); // NPWP tidak wajib
        $this->assertNotNull($this->customer->fresh()->documents_consent_at);

        $this->book()->assertForbidden(); // masih diperiksa
        $this->upload('ktp')->assertStatus(422); // tidak bisa diganti saat diperiksa

        $this->asAdmin()->getJson('/api/admin/dashboard')->assertJsonPath('data.action.pending_verifications', 1);
        $this->getJson('/api/admin/customers/budi@test.com/documents')->assertOk()
            ->assertJsonCount(3, 'data.documents');
        $this->patchJson('/api/admin/customers/budi@test.com/verify')->assertOk()
            ->assertJsonPath('data.user.verification_status', 'verified');

        $this->book()->assertCreated();
        $this->upload('ktp')->assertStatus(422); // tidak bisa diganti setelah disetujui
    }

    public function test_rejection_requires_reason_and_allows_reupload(): void
    {
        $this->completeAndSubmit();

        $this->asAdmin()->patchJson('/api/admin/customers/budi@test.com/reject', [])->assertStatus(422);
        $this->patchJson('/api/admin/customers/budi@test.com/reject', ['note' => 'Foto KTP buram'])->assertOk();
        $this->assertSame('Foto KTP buram', $this->customer->fresh()->verification_note);
        $this->patchJson('/api/admin/customers/budi@test.com/verify')->assertStatus(422);
        $this->book()->assertForbidden();

        $this->upload('ktp')->assertOk();
        $this->submit()->assertOk();
        $this->assertNull($this->customer->fresh()->verification_note);
    }

    public function test_files_are_encrypted_and_private(): void
    {
        $this->upload('ktp')->assertOk()->assertJsonMissingPath('data.path');

        $path = UserDocument::first()->path;
        $stored = Storage::disk('documents')->get($path);
        $this->assertStringStartsNotWith("\xFF\xD8", $stored); // bukan JPEG mentah

        $response = $this->get('/api/documents/ktp')->assertOk()->assertHeader('Content-Type', 'image/jpeg');
        $this->assertStringStartsWith("\xFF\xD8", $response->getContent());
        $this->assertStringContainsString('no-store', $response->headers->get('Cache-Control'));

        // Mengganti dokumen menghapus file lama.
        $this->upload('ktp')->assertOk();
        Storage::disk('documents')->assertMissing($path);
        $this->assertSame(1, UserDocument::count());

        // Penyewa lain hanya melihat miliknya sendiri, dan tidak bisa lewat jalur admin.
        $other = $this->makeUser('customer', 'lain@test.com', 'incomplete');
        $this->actingAs($other, 'sanctum');
        $this->getJson('/api/documents/ktp')->assertNotFound();
        $this->getJson('/api/admin/customers/budi@test.com/documents/ktp')->assertForbidden();
        $this->patchJson('/api/admin/customers/lain@test.com/verify')->assertForbidden();

        $this->asAdmin()->get('/api/admin/customers/budi@test.com/documents/ktp')->assertOk();
    }

    public function test_guest_cannot_read_documents(): void
    {
        $this->getJson('/api/documents/ktp')->assertUnauthorized();
        $this->getJson('/api/admin/customers/budi@test.com/documents/ktp')->assertUnauthorized();
    }

    public function test_invalid_uploads_are_rejected(): void
    {
        $this->upload('sim')->assertStatus(422);
        $this->upload('ktp', UploadedFile::fake()->create('virus.php', 10, 'application/x-php'))->assertStatus(422);
        $this->upload('ktp', UploadedFile::fake()->createWithContent('palsu.jpg', '<?php echo 1;'))->assertStatus(422);
        $this->upload('ktp', UploadedFile::fake()->image('besar.jpg')->size(2500))->assertStatus(422);
        $this->postJson('/api/documents/submit', ['consent' => false])->assertStatus(422);

        $this->assertSame(0, UserDocument::count());
    }

    public function test_user_cannot_set_own_verification_status(): void
    {
        $this->postJson('/api/auth/register', [
            'name' => 'Curang', 'email' => 'curang@test.com', 'password' => 'password123',
            'password_confirmation' => 'password123', 'verification_status' => 'verified',
        ])->assertCreated()->assertJsonPath('data.user.verification_status', 'incomplete');
    }
}

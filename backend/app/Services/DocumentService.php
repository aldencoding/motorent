<?php

namespace App\Services;

use App\Models\User;
use App\Models\UserDocument;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;

/**
 * Dokumen identitas penyewa. File disimpan terenkripsi (APP_KEY) di disk privat dan
 * hanya bisa dibaca lewat endpoint yang memeriksa login.
 */
class DocumentService
{
    private const MAX_PIXELS = 25_000_000;

    public function store(User $user, string $type, UploadedFile $file): void
    {
        $this->assertEditable($user);
        $jpeg = $this->normalize($file);
        $path = Str::uuid().'.bin';
        Storage::disk('documents')->put($path, Crypt::encryptString($jpeg));

        $old = $user->documents()->where('type', $type)->value('path');
        UserDocument::updateOrCreate(['user_email' => $user->email, 'type' => $type], ['path' => $path]);
        if ($old) {
            Storage::disk('documents')->delete($old);
        }
    }

    /** Isi file JPEG yang sudah didekripsi. */
    public function read(User $user, string $type): string
    {
        $document = $user->documents()->where('type', $type)->firstOrFail();
        $encrypted = Storage::disk('documents')->get($document->path);
        if ($encrypted === null) {
            abort(404, 'File dokumen tidak ditemukan.');
        }

        return Crypt::decryptString($encrypted);
    }

    public function submit(User $user): void
    {
        $this->assertEditable($user);
        $missing = array_diff(UserDocument::REQUIRED_TYPES, $user->documents()->pluck('type')->all());
        if ($missing) {
            abort(422, 'Lengkapi dulu foto KTP, selfie dengan KTP, dan Kartu Keluarga.');
        }

        $this->setStatus($user, User::VERIFICATION_PENDING, ['documents_consent_at' => now()]);
    }

    public function approve(User $user): void
    {
        DB::transaction(function () use ($user) {
            $user = $this->lock($user);
            if ($user->verification_status !== User::VERIFICATION_PENDING) {
                abort(422, 'Hanya akun yang menunggu verifikasi yang dapat disetujui.');
            }
            $this->setStatus($user, User::VERIFICATION_VERIFIED, ['verified_at' => now()]);
        });
    }

    /** Menolak pengajuan, atau mencabut verifikasi yang sudah diberikan. */
    public function reject(User $user, string $note): void
    {
        DB::transaction(function () use ($user, $note) {
            $user = $this->lock($user);
            if (! in_array($user->verification_status, [User::VERIFICATION_PENDING, User::VERIFICATION_VERIFIED], true)) {
                abort(422, 'Akun ini belum mengajukan verifikasi.');
            }
            $this->setStatus($user, User::VERIFICATION_REJECTED, ['verification_note' => $note, 'verified_at' => null]);
        });
    }

    private function lock(User $user): User
    {
        return User::lockForUpdate()->findOrFail($user->email);
    }

    // Dokumen tidak boleh diganti saat sedang diperiksa atau setelah disetujui.
    private function assertEditable(User $user): void
    {
        if ($user->verification_status === User::VERIFICATION_PENDING) {
            abort(422, 'Dokumen sedang diperiksa admin.');
        }
        if ($user->verification_status === User::VERIFICATION_VERIFIED) {
            abort(422, 'Akun sudah terverifikasi.');
        }
    }

    private function setStatus(User $user, string $status, array $extra = []): void
    {
        // Catatan penolakan lama dibersihkan kecuali diisi ulang lewat $extra.
        $user->forceFill(array_merge(['verification_status' => $status, 'verification_note' => null], $extra))->save();
    }

    /** Gambar digambar ulang menjadi JPEG: metadata (termasuk lokasi GPS) dan isi sisipan ikut terbuang. */
    private function normalize(UploadedFile $file): string
    {
        $info = @getimagesize($file->getRealPath());
        if (! $info || $info[0] * $info[1] > self::MAX_PIXELS) {
            abort(422, 'Gambar tidak dapat dibaca atau resolusinya terlalu besar.');
        }
        $image = @imagecreatefromstring($file->getContent());
        if (! $image) {
            abort(422, 'Gambar tidak dapat dibaca.');
        }

        // Terapkan orientasi EXIF sebelum metadatanya hilang.
        if ($info[2] === IMAGETYPE_JPEG && function_exists('exif_read_data')) {
            $angle = [3 => 180, 6 => 270, 8 => 90][@exif_read_data($file->getRealPath())['Orientation'] ?? 1] ?? 0;
            if ($angle) {
                $image = imagerotate($image, $angle, 0);
            }
        }

        // Latar putih untuk PNG transparan.
        $canvas = imagecreatetruecolor(imagesx($image), imagesy($image));
        imagefill($canvas, 0, 0, imagecolorallocate($canvas, 255, 255, 255));
        imagecopy($canvas, $image, 0, 0, 0, 0, imagesx($image), imagesy($image));

        ob_start();
        imagejpeg($canvas, null, 85);

        return ob_get_clean();
    }
}

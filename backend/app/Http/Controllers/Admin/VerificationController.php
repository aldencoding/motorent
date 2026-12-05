<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Http\Controllers\DocumentController;
use App\Http\Responses\ApiResponse;
use App\Models\User;
use App\Services\DocumentService;
use Illuminate\Http\Request;

/** Pemeriksaan dokumen penyewa oleh admin. */
class VerificationController extends Controller
{
    public function __construct(private DocumentService $documents)
    {
    }

    public function show(string $email)
    {
        return $this->summary($this->customer($email));
    }

    public function file(string $email, string $type)
    {
        return DocumentController::image($this->documents->read($this->customer($email), $type));
    }

    public function approve(string $email)
    {
        $user = $this->customer($email);
        $this->documents->approve($user);

        return $this->summary($user, 'Akun terverifikasi.');
    }

    public function reject(Request $request, string $email)
    {
        $data = $request->validate(['note' => 'required|string|max:500'], ['note.required' => 'Isi alasan penolakan.']);
        $user = $this->customer($email);
        $this->documents->reject($user, $data['note']);

        return $this->summary($user, 'Verifikasi ditolak.');
    }

    private function customer(string $email): User
    {
        return User::where('role', User::ROLE_CUSTOMER)->findOrFail($email);
    }

    private function summary(User $user, string $message = 'OK')
    {
        $user->refresh();

        return ApiResponse::success([
            'user' => $user,
            'documents' => $user->documents()->pluck('type'),
        ], $message);
    }
}

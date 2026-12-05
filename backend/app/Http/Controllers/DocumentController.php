<?php

namespace App\Http\Controllers;

use App\Http\Responses\ApiResponse;
use App\Models\User;
use App\Models\UserDocument;
use App\Services\DocumentService;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

/** Dokumen milik penyewa yang sedang login. */
class DocumentController extends Controller
{
    public function __construct(private DocumentService $documents)
    {
    }

    public function index(Request $request)
    {
        return $this->summary($request->user());
    }

    public function store(Request $request)
    {
        $data = $request->validate([
            'type' => ['required', Rule::in(UserDocument::TYPES)],
            // Batas di bawah upload_max_filesize bawaan PHP (2 MB).
            'file' => 'required|file|image|mimes:jpg,jpeg,png|max:1900',
        ], [
            'file.max' => 'Ukuran foto maksimal 1,9 MB.',
            'file.mimes' => 'Foto harus berformat JPG atau PNG.',
        ]);

        $this->documents->store($request->user(), $data['type'], $data['file']);

        return $this->summary($request->user(), 'Dokumen tersimpan.');
    }

    public function show(Request $request, string $type)
    {
        return self::image($this->documents->read($request->user(), $type));
    }

    public function submit(Request $request)
    {
        $request->validate(['consent' => 'accepted'], [
            'consent.accepted' => 'Anda harus menyetujui penggunaan data untuk verifikasi.',
        ]);
        $this->documents->submit($request->user());

        return $this->summary($request->user(), 'Dokumen dikirim untuk diverifikasi.');
    }

    public static function image(string $jpeg)
    {
        return response($jpeg, 200, ['Content-Type' => 'image/jpeg', 'Cache-Control' => 'no-store, private']);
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

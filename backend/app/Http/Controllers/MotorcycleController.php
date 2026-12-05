<?php

namespace App\Http\Controllers;

use App\Http\Responses\ApiResponse;
use App\Models\Motorcycle;
use App\Services\PaymentService;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class MotorcycleController extends Controller
{
    // Customer hanya melihat is_active=true. Admin melihat semuanya.
    // Jika start_date & end_date dikirim, tiap motor diberi is_booked (disetujui atau menunggu pembayaran).
    public function index(Request $request)
    {
        $dates = $request->validate([
            'start_date' => 'required_with:end_date|date_format:Y-m-d',
            'end_date' => 'required_with:start_date|date_format:Y-m-d|after_or_equal:start_date',
        ]);

        $query = Motorcycle::query()->orderBy('name');

        if ($dates) {
            app(PaymentService::class)->expireOverdue();
            $query->withExists(['bookings as is_booked' => fn ($q) => $q->blockingOverlapping(
                $dates['start_date'], $dates['end_date'],
            )]);
        }

        if (! $request->user()->isAdmin()) {
            $query->where('is_active', true);
        }

        return ApiResponse::success($query->get());
    }

    public function show(Request $request, string $plateNumber)
    {
        $query = Motorcycle::query();

        if (! $request->user()->isAdmin()) {
            $query->where('is_active', true);
        }

        return ApiResponse::success($query->findOrFail($plateNumber));
    }

    public function store(Request $request)
    {
        $data = $request->validate($this->rules());
        $motorcycle = Motorcycle::create($data);

        return ApiResponse::success($motorcycle->fresh(), 'Motor berhasil ditambahkan.', 201);
    }

    public function update(Request $request, string $plateNumber)
    {
        $motorcycle = Motorcycle::findOrFail($plateNumber);
        $data = $request->validate($this->rules(updating: true));
        $motorcycle->update($data);

        return ApiResponse::success($motorcycle->fresh(), 'Motor berhasil diperbarui.');
    }

    // Jika sudah punya booking: soft deactivate (is_active=false), bukan hard delete.
    public function destroy(string $plateNumber)
    {
        $motorcycle = Motorcycle::findOrFail($plateNumber);

        if ($motorcycle->bookings()->exists()) {
            $motorcycle->update(['is_active' => false]);

            return ApiResponse::success($motorcycle->fresh(), 'Motor sudah memiliki booking, jadi dinonaktifkan (tidak dihapus).');
        }

        $motorcycle->delete();

        return ApiResponse::success(null, 'Motor berhasil dihapus.');
    }

    private function rules(bool $updating = false): array
    {
        $rules = [
            'name' => 'required|string|max:255',
            'brand' => 'required|string|max:100',
            'model' => 'required|string|max:100',
            'category' => ['sometimes', 'required', Rule::in(Motorcycle::CATEGORIES)],
            'year' => 'required|integer|min:1990|max:'.(date('Y') + 1),
            'price_per_day' => 'required|numeric|min:1|max:99999999',
            'description' => 'nullable|string|max:2000',
            'image_url' => 'nullable|url|max:255',
            'status' => ['required', Rule::in(Motorcycle::STATUSES)],
            'is_active' => 'sometimes|boolean',
        ];

        // plate_number adalah primary key: wajib & unik saat tambah, tidak bisa diubah saat edit.
        if (! $updating) {
            $rules['plate_number'] = ['required', 'string', 'max:20', 'unique:motorcycles,plate_number'];
        }

        return $rules;
    }
}

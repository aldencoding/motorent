<?php

namespace App\Services;

use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\PendingRequest;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use RuntimeException;

/**
 * Pembungkus API Midtrans. Alamatnya diset di config/services.php (saat ini Sandbox saja).
 * RuntimeException dilempar jika Midtrans tidak bisa dihubungi atau menolak permintaan.
 */
class MidtransClient
{
    public function isConfigured(): bool
    {
        return filled(config('services.midtrans.server_key'));
    }

    /** @return array{token: string, redirect_url: string} */
    public function createSnapTransaction(array $payload): array
    {
        $response = $this->send(fn (PendingRequest $http) => $http->post(
            config('services.midtrans.snap_url').'/transactions', $payload,
        ));

        if (! $response->successful() || ! $response->json('token') || ! $response->json('redirect_url')) {
            Log::warning('Midtrans menolak transaksi Snap.', [
                'status' => $response->status(), 'errors' => $response->json('error_messages'),
            ]);
            throw new RuntimeException('Midtrans menolak transaksi.');
        }

        return ['token' => $response->json('token'), 'redirect_url' => $response->json('redirect_url')];
    }

    /** Null jika transaksi belum ada di Midtrans (penyewa belum memilih metode bayar). */
    public function status(string $orderId): ?array
    {
        $response = $this->send(fn (PendingRequest $http) => $http->get(
            config('services.midtrans.api_url')."/{$orderId}/status",
        ));

        // Midtrans bisa memakai HTTP 404 atau HTTP 200 dengan status_code "404".
        if ($response->status() === 404 || (string) $response->json('status_code') === '404') {
            return null;
        }
        if (! $response->successful() || ! $response->json('transaction_status')) {
            throw new RuntimeException('Gagal membaca status pembayaran.');
        }

        return $response->json();
    }

    /** Menutup transaksi yang belum dibayar. Gagal tidak masalah: transaksi juga kedaluwarsa sendiri. */
    public function expire(string $orderId): void
    {
        try {
            $this->send(fn (PendingRequest $http) => $http->post(
                config('services.midtrans.api_url')."/{$orderId}/expire",
            ));
        } catch (RuntimeException $e) {
            Log::info('Midtrans expire gagal.', ['order_id' => $orderId]);
        }
    }

    /** signature_key = SHA512(order_id + status_code + gross_amount + ServerKey) */
    public function hasValidSignature(array $data): bool
    {
        foreach (['order_id', 'status_code', 'gross_amount', 'signature_key'] as $field) {
            if (! isset($data[$field]) || ! is_scalar($data[$field])) {
                return false;
            }
        }
        $expected = hash('sha512', $data['order_id'].$data['status_code'].$data['gross_amount']
            .config('services.midtrans.server_key'));

        return $this->isConfigured() && hash_equals($expected, (string) $data['signature_key']);
    }

    private function send(callable $request)
    {
        if (! $this->isConfigured()) {
            throw new RuntimeException('Server Key Midtrans belum diisi.');
        }

        try {
            return $request(Http::withBasicAuth(config('services.midtrans.server_key'), '')
                ->acceptJson()->asJson()->timeout(10));
        } catch (ConnectionException $e) {
            throw new RuntimeException('Midtrans tidak dapat dihubungi.', previous: $e);
        }
    }
}

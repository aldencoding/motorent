<?php

namespace App\Http\Controllers;

use App\Http\Responses\ApiResponse;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;

class AuthController extends Controller
{
    public function register(Request $request)
    {
        $data = $request->validate([
            'name' => 'required|string|max:255',
            'email' => 'required|email|max:255|unique:users,email',
            'password' => 'required|string|min:8|confirmed',
            'phone' => 'nullable|string|max:20',
            'address' => 'nullable|string|max:500',
        ]);

        // Register publik selalu menjadi customer.
        $user = User::create($data);
        $user->role = User::ROLE_CUSTOMER;
        $user->verification_status = User::VERIFICATION_INCOMPLETE; // wajib unggah dokumen
        $user->save();

        return ApiResponse::success([
            'user' => $user->fresh(),
            'token' => $user->createToken('mobile')->plainTextToken,
        ], 'Registrasi berhasil.', 201);
    }

    public function login(Request $request)
    {
        $data = $request->validate([
            'email' => 'required|email',
            'password' => 'required|string',
        ]);

        $user = User::where('email', $data['email'])->first();

        if (! $user || ! Hash::check($data['password'], $user->password)) {
            return ApiResponse::error('Email atau password salah.', 401);
        }

        return ApiResponse::success([
            'user' => $user,
            'token' => $user->createToken('mobile')->plainTextToken,
        ], 'Login berhasil.');
    }

    public function logout(Request $request)
    {
        $request->user()->currentAccessToken()->delete();

        return ApiResponse::success(null, 'Logout berhasil.');
    }

    public function me(Request $request)
    {
        return ApiResponse::success($request->user());
    }
}

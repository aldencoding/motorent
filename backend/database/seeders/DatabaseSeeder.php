<?php

namespace Database\Seeders;

use App\Models\Motorcycle;
use App\Models\User;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $this->seedUser('admin@motorent.com', 'Admin MotoRent', User::ROLE_ADMIN, '081200000001', 'Kantor MotoRent');
        $this->seedUser('customer@motorent.com', 'Customer Demo', User::ROLE_CUSTOMER, '081200000002', 'Jl. Contoh No. 1');

        $motorcycles = [
            ['Honda Beat', 'Honda', 'Beat', 2022, 'B 1001 MTR', 80000],
            ['Honda Vario', 'Honda', 'Vario 125', 2022, 'B 1002 MTR', 100000],
            ['Yamaha NMAX', 'Yamaha', 'NMAX 155', 2023, 'B 1003 MTR', 150000],
            ['Yamaha Aerox', 'Yamaha', 'Aerox 155', 2023, 'B 1004 MTR', 130000],
            ['Honda Scoopy', 'Honda', 'Scoopy', 2022, 'B 1005 MTR', 90000],
        ];

        foreach ($motorcycles as [$name, $brand, $model, $year, $plate, $price]) {
            Motorcycle::updateOrCreate(['plate_number' => $plate], [
                'name' => $name,
                'brand' => $brand,
                'model' => $model,
                'category' => 'matic',
                'year' => $year,
                'price_per_day' => $price,
                'description' => "$name tahun $year, kondisi terawat dan siap pakai.",
                'status' => Motorcycle::STATUS_AVAILABLE,
                'is_active' => true,
            ]);
        }

        $this->call(CategorySampleSeeder::class);
    }

    private function seedUser(string $email, string $name, string $role, string $phone, string $address): void
    {
        $user = User::firstOrNew(['email' => $email]);
        $user->fill(['name' => $name, 'password' => 'password123', 'phone' => $phone, 'address' => $address]);
        $user->role = $role; // role tidak mass-assignable
        $user->save();
    }
}

<?php

namespace Database\Seeders;

use App\Models\Motorcycle;
use Illuminate\Database\Seeder;

/**
 * Motor contoh untuk kategori selain matic. Aman dijalankan pada data yang sudah ada:
 * hanya menambah plat yang belum terdaftar, tidak mengubah motor atau akun lain.
 */
class CategorySampleSeeder extends Seeder
{
    public function run(): void
    {
        $motorcycles = [
            ['Honda Supra X', 'Honda', 'Supra X 125', 'bebek', 2022, 'B 2001 MTR', 70000],
            ['Yamaha Jupiter Z1', 'Yamaha', 'Jupiter Z1', 'bebek', 2021, 'B 2002 MTR', 65000],
            ['Honda CBR150R', 'Honda', 'CBR150R', 'sport', 2023, 'B 3001 MTR', 200000],
            ['Honda CRF150L', 'Honda', 'CRF150L', 'adventure', 2023, 'B 4001 MTR', 220000],
            ['Kawasaki Ninja 650', 'Kawasaki', 'Ninja 650', 'moge', 2022, 'B 5001 MTR', 600000],
        ];

        foreach ($motorcycles as [$name, $brand, $model, $category, $year, $plate, $price]) {
            Motorcycle::firstOrCreate(['plate_number' => $plate], [
                'name' => $name,
                'brand' => $brand,
                'model' => $model,
                'category' => $category,
                'year' => $year,
                'price_per_day' => $price,
                'description' => "$name tahun $year, kondisi terawat dan siap pakai.",
                'status' => Motorcycle::STATUS_AVAILABLE,
                'is_active' => true,
            ]);
        }
    }
}

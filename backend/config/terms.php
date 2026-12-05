<?php

/*
 * Syarat & Ketentuan sewa motor (CONTOH, sesuaikan dengan aturan rental yang sebenarnya).
 * Naikkan 'version' setiap kali isinya berubah: versi yang disetujui disimpan di tiap booking,
 * dan penyewa wajib menyetujui versi terbaru.
 */
return [
    'version' => '1.2',

    'sections' => [
        [
            'title' => 'Persyaratan penyewa',
            'body' => 'Penyewa berusia minimal 17 tahun, memiliki KTP dan SIM C yang masih berlaku, serta menunjukkannya saat mengambil motor.',
        ],
        [
            'title' => 'Dokumen identitas',
            'body' => 'Akun harus terverifikasi sebelum menyewa. Foto KTP, selfie dengan KTP, Kartu Keluarga, dan NPWP (opsional) hanya digunakan untuk verifikasi dan jaminan sewa, serta hanya dapat dilihat pemilik akun dan admin.',
        ],
        [
            'title' => 'Pemesanan dan pembayaran',
            'body' => 'Pesanan harus dibayar sebelum batas waktu yang tertera di aplikasi. Selama menunggu pembayaran tanggal motor ditahan untuk penyewa; pesanan disetujui otomatis setelah lunas dan kedaluwarsa jika tidak dibayar.',
        ],
        [
            'title' => 'Masa sewa dan pengembalian',
            'body' => 'Tanggal selesai ikut dihitung sebagai hari sewa. Motor dikembalikan tepat waktu; keterlambatan dapat dikenai biaya tambahan sesuai ketentuan rental.',
        ],
        [
            'title' => 'Penggunaan motor',
            'body' => 'Motor hanya digunakan oleh penyewa, tidak boleh dipindahtangankan atau disewakan kembali, dan tidak boleh dipakai untuk kegiatan yang melanggar hukum. Penyewa wajib mematuhi aturan lalu lintas dan memakai helm.',
        ],
        [
            'title' => 'Kerusakan dan kehilangan',
            'body' => 'Penyewa bertanggung jawab atas kerusakan, kehilangan, dan denda lalu lintas yang timbul selama masa sewa.',
        ],
        [
            'title' => 'Pembatalan',
            'body' => 'Pesanan dapat dibatalkan oleh penyewa selama belum dibayar. Pengembalian dana untuk pembayaran yang diterima setelah pesanan batal atau kedaluwarsa diurus bersama admin.',
        ],
    ],
];

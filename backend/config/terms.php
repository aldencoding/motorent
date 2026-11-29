<?php

/*
 * Syarat & Ketentuan sewa motor (CONTOH, sesuaikan dengan aturan rental yang sebenarnya).
 * Naikkan 'version' setiap kali isinya berubah: versi yang disetujui disimpan di tiap booking,
 * dan penyewa wajib menyetujui versi terbaru.
 */
return [
    'version' => '1.0',

    'sections' => [
        [
            'title' => 'Persyaratan penyewa',
            'body' => 'Penyewa berusia minimal 17 tahun, memiliki KTP dan SIM C yang masih berlaku, serta menunjukkannya saat mengambil motor.',
        ],
        [
            'title' => 'Pemesanan dan persetujuan',
            'body' => 'Pesanan berstatus menunggu sampai disetujui admin. Motor belum dipastikan untuk penyewa sebelum pesanan disetujui.',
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
            'body' => 'Pesanan dapat dibatalkan oleh penyewa selama statusnya masih menunggu persetujuan.',
        ],
    ],
];

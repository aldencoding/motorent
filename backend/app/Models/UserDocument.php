<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['user_email', 'type', 'path'])]
#[Hidden(['path', 'user_email', 'id'])]
class UserDocument extends Model
{
    public const TYPES = ['ktp', 'selfie', 'kk', 'npwp'];

    /** NPWP opsional. */
    public const REQUIRED_TYPES = ['ktp', 'selfie', 'kk'];
}

<?php

use App\Http\Controllers\BenchController;
use Illuminate\Support\Facades\Route;

Route::get('/json', [BenchController::class, 'json']);
Route::get('/db', [BenchController::class, 'db']);
Route::get('/queries', [BenchController::class, 'queries']);
Route::get('/fortunes', [BenchController::class, 'fortunes']);
Route::get('/updates', [BenchController::class, 'updates']);
Route::get('/bulk', [BenchController::class, 'bulk']);

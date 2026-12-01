<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * The teacher no longer sets the language track: the game picks it from the language the
     * child chose, and each test result sends the track it was taken in.
     */
    public function up(): void
    {
        Schema::table('students', function (Blueprint $table) {
            $table->dropColumn('language_track');
        });
        Schema::table('sections', function (Blueprint $table) {
            $table->dropColumn('language_track');
        });
    }

    public function down(): void
    {
        Schema::table('sections', function (Blueprint $table) {
            $table->string('language_track', 16)->default('bridge');
        });
        Schema::table('students', function (Blueprint $table) {
            $table->string('language_track', 16)->nullable();
        });
    }
};

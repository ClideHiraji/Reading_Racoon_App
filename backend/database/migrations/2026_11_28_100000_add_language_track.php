<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * The game's language track: "bridge" (Bisaya, then Filipino, then English) or "english".
     * The teacher sets it for a section; a learner can have their own (null = the section's).
     */
    public function up(): void
    {
        Schema::table('sections', function (Blueprint $table) {
            $table->string('language_track', 16)->default('bridge');
        });
        Schema::table('students', function (Blueprint $table) {
            $table->string('language_track', 16)->nullable();
        });
    }

    public function down(): void
    {
        Schema::table('students', function (Blueprint $table) {
            $table->dropColumn('language_track');
        });
        Schema::table('sections', function (Blueprint $table) {
            $table->dropColumn('language_track');
        });
    }
};

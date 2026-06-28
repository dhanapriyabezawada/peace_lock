package com.example.peace_lock

import android.content.Context

object BlockedNumberStorage {

    private const val PREF_NAME = "peace_lock_prefs"
    private const val KEY_NUMBERS = "blocked_numbers"

    fun saveNumbers(
        context: Context,
        numbers: Set<String>
    ) {
        val prefs =
            context.getSharedPreferences(
                PREF_NAME,
                Context.MODE_PRIVATE
            )

        prefs.edit()
            .putStringSet(
                KEY_NUMBERS,
                numbers
            )
            .apply()
    }

    fun getNumbers(
        context: Context
    ): Set<String> {

        val prefs =
            context.getSharedPreferences(
                PREF_NAME,
                Context.MODE_PRIVATE
            )

        return prefs.getStringSet(
            KEY_NUMBERS,
            emptySet()
        ) ?: emptySet()
    }
}
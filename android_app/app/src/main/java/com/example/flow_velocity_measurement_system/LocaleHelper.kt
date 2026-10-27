package com.example.flow_velocity_measurement_system

import android.content.Context
import android.content.res.Configuration
import java.util.Locale

/**
 * Stores and applies the in-app interface language.
 *
 * The interface language is kept separate from the system locale so that the
 * one-tap toggle can switch between Chinese and English without recreating the
 * Activity, which would tear down the live BLE link used for data acquisition.
 */
object LocaleHelper {

    const val LANGUAGE_CHINESE = "zh"
    const val LANGUAGE_ENGLISH = "en"

    private const val PREFERENCES_NAME = "app_settings"
    private const val KEY_LANGUAGE = "app_language"

    /**
     * Returns the stored interface language. On first launch, before the user
     * has ever toggled, the system locale decides the default.
     */
    fun getLanguage(context: Context): String {
        val stored = context.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)
            .getString(KEY_LANGUAGE, null)
        if (stored == LANGUAGE_CHINESE || stored == LANGUAGE_ENGLISH) return stored

        val systemLanguage = context.resources.configuration.locales[0].language
        return if (systemLanguage == LANGUAGE_CHINESE) LANGUAGE_CHINESE else LANGUAGE_ENGLISH
    }

    fun setLanguage(context: Context, language: String) {
        context.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_LANGUAGE, language)
            .apply()
    }

    /** Flips the stored interface language and returns the new value. */
    fun toggleLanguage(context: Context): String {
        val next = if (getLanguage(context) == LANGUAGE_CHINESE) LANGUAGE_ENGLISH else LANGUAGE_CHINESE
        setLanguage(context, next)
        return next
    }

    /**
     * Returns a context whose resources resolve to [language]. Providing this
     * context through [androidx.compose.ui.platform.LocalContext] makes every
     * string lookup switch language immediately, with no Activity recreation.
     */
    fun localizedContext(context: Context, language: String): Context {
        val configuration = Configuration(context.resources.configuration)
        configuration.setLocale(Locale.forLanguageTag(language))
        return context.createConfigurationContext(configuration)
    }
}

package com.example.flow_velocity_measurement_system

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/**
 * Verifies the bilingual interface without a device or emulator.
 *
 * The app ships one Chinese resource file (`values/strings.xml`, the default)
 * and one English resource file (`values-en/strings.xml`, whose wording follows
 * the English paper). These tests guard the contract between them, so that a
 * missing or half-translated string fails the build instead of silently falling
 * back to Chinese at runtime.
 */
class InterfaceTranslationTest {

    /** Unit tests run with the module directory as working directory. */
    private val moduleDir = sequenceOf(File("."), File("app"))
        .first { File(it, "src/main/res").isDirectory }

    private val chineseStrings = File(moduleDir, "src/main/res/values/strings.xml")
    private val englishStrings = File(moduleDir, "src/main/res/values-en/strings.xml")
    private val sourceDir =
        File(moduleDir, "src/main/java/com/example/flow_velocity_measurement_system")

    /** Names intentionally written in Chinese inside the English resources. */
    private val chineseAllowedInEnglish = setOf("switch_language")

    private val stringEntry = Regex("""<string name="([A-Za-z0-9_]+)">(.*?)</string>""", RegexOption.DOT_MATCHES_ALL)
    private val formatPlaceholder = Regex("""%[0-9]+${'$'}[sd]""")
    private val cjk = Regex("""[\u4e00-\u9fff]""")
    private val stringReference = Regex("""R\.string\.([A-Za-z0-9_]+)""")

    private fun entries(file: File): Map<String, String> {
        assertTrue("resource file not found: ${file.absolutePath}", file.isFile)
        val content = file.readText(Charsets.UTF_8)
        val parsed = stringEntry.findAll(content).associate { it.groupValues[1] to it.groupValues[2] }
        assertTrue("no <string> entries parsed from ${file.name}", parsed.isNotEmpty())
        return parsed
    }

    @Test
    fun chineseAndEnglishDefineTheSameStrings() {
        val chinese = entries(chineseStrings).keys
        val english = entries(englishStrings).keys
        assertEquals(
            "strings missing from values-en/strings.xml: ${chinese - english}",
            emptySet<String>(), chinese - english
        )
        assertEquals(
            "strings without a Chinese counterpart: ${english - chinese}",
            emptySet<String>(), english - chinese
        )
    }

    @Test
    fun englishTextContainsNoUntranslatedChinese() {
        val leftovers = entries(englishStrings)
            .filterKeys { it !in chineseAllowedInEnglish }
            .filterValues { cjk.containsMatchIn(it) }
            .keys
        assertEquals(
            "English strings still containing Chinese: $leftovers",
            emptySet<String>(), leftovers
        )
    }

    @Test
    fun everyReferencedStringResourceExists() {
        val referenced = sourceDir.listFiles { f -> f.extension == "kt" }.orEmpty()
            .joinToString("\n") { it.readText(Charsets.UTF_8) }
            .let { sources -> stringReference.findAll(sources).map { it.groupValues[1] }.toSet() }
        val defined = entries(chineseStrings).keys
        assertEquals(
            "R.string references without a resource entry: ${referenced - defined}",
            emptySet<String>(), referenced - defined
        )
    }

    @Test
    fun formatPlaceholdersMatchAcrossLanguages() {
        val chinese = entries(chineseStrings)
        val english = entries(englishStrings)
        val mismatched = chinese.keys.filter { key ->
            val expected = formatPlaceholder.findAll(chinese.getValue(key)).map { it.value }.toSet()
            val actual = formatPlaceholder.findAll(english[key].orEmpty()).map { it.value }.toSet()
            expected != actual
        }
        assertEquals(
            "format placeholders differ between Chinese and English: $mismatched",
            emptyList<String>(), mismatched
        )
    }

    @Test
    fun englishSensitivityCoefficientUsesPaperTerminology() {
        val english = entries(englishStrings)
        assertEquals("Gauge Factor Ks", english["param_gauge_factor"])
        assertEquals("Flow Velocity Measurement System", english["screen_title"])
        assertEquals("Reference Velocity v (m/s)", english["label_reference_velocity"])
    }
}

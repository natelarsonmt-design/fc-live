package com.homestandlive.app.data

import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive

// Lenient JSON reading, matching the Swift decoders' tolerance: the feeds
// send numbers as strings (and vice versa), nulls, and the odd malformed
// section, none of which should sink the whole document.

internal val lenientJson = Json { ignoreUnknownKeys = true; isLenient = true }

internal fun parseJson(text: String): JsonElement? =
    try { lenientJson.parseToJsonElement(text) } catch (_: Exception) { null }

internal operator fun JsonElement?.get(key: String): JsonElement? =
    (this as? JsonObject)?.get(key)?.takeUnless { it is JsonNull }

internal val JsonElement?.obj: JsonObject? get() = this as? JsonObject
internal val JsonElement?.arr: JsonArray? get() = this as? JsonArray

/** A string, number or bool as text; null for objects, arrays and null. */
internal val JsonElement?.str: String?
    get() = (this as? JsonPrimitive)?.takeUnless { it is JsonNull }?.content

/** An Int written as a number or a string ("12", " 7 "); null otherwise. */
internal val JsonElement?.int: Int?
    get() {
        val p = this as? JsonPrimitive ?: return null
        if (p is JsonNull) return null
        return p.content.trim().toIntOrNull() ?: p.content.trim().toDoubleOrNull()?.toInt()
    }

internal val JsonElement?.bool: Boolean?
    get() = when ((this as? JsonPrimitive)?.content?.lowercase()) {
        "true" -> true
        "false" -> false
        else -> null
    }

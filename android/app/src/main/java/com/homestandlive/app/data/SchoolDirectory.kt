package com.homestandlive.app.data

import com.homestandlive.app.model.Conference
import com.homestandlive.app.model.Edition
import com.homestandlive.app.model.School

/**
 * Every school in this edition, for the Schools side of the launch wheel:
 * each with the conference it plays in (the one it is a full member of, else
 * the first that lists it as an affiliate), in alphabetical order.
 * Same as Shared/SchoolDirectory.swift.
 */
object SchoolDirectory {
    data class Entry(val school: School, val conference: Conference) {
        /** The letter it files under on the A–Z bar. */
        val initial: Char get() = school.name.trim().firstOrNull()?.uppercaseChar() ?: '#'
    }

    val all: List<Entry> by lazy { build(Edition.conferences) }

    fun build(conferences: List<Conference>): List<Entry> {
        val sets = conferences.map { it to SampleData.forConference(it).schools }
        val home = LinkedHashMap<String, Entry>()
        for ((c, schools) in sets) for (s in schools) if (s.id in c.fullMembers) home.putIfAbsent(s.id, Entry(s, c))
        for ((c, schools) in sets) for (s in schools) if (s.id in c.affiliates) home.putIfAbsent(s.id, Entry(s, c))
        return home.values.sortedWith(compareBy(String.CASE_INSENSITIVE_ORDER) { it.school.name })
    }

    fun entry(id: String?): Entry? = all.firstOrNull { it.school.id == id }

    /** Schools whose name, nickname, abbreviation or conference contain
     *  every word typed ("carroll", "saints", "whac", "st francis"). */
    fun search(query: String, entries: List<Entry> = all): List<Entry> {
        val words = query.lowercase().split(' ', '\t').filter { it.isNotBlank() }
        if (words.isEmpty()) return entries
        return entries.filter { e ->
            val text = listOf(
                e.school.name, e.school.nickname, e.school.abbreviation,
                e.conference.shortName, e.conference.name, e.conference.abbreviation,
            ).joinToString(" ").lowercase()
            words.all { it in text }
        }
    }
}

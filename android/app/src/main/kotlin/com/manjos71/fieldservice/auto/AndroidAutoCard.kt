package com.manjos71.fieldservice.auto

data class AndroidAutoCard(
    val id: String,
    val title: String,
    val subtitle: String,
    val notes: String?,
    val navigationQuery: String,
    val daysSince: Int?,
    val stage: String?,
    /** Caminho do asset Flutter do bonequinho (ex.: assets/icons/card_male_now.png). */
    val avatar: String?,
) {
    /** Ex.: "49 dias · 2a visita" */
    val statusLine: String
        get() = listOfNotNull(
            daysSince?.let { if (it == 1) "1 dia" else "$it dias" },
            stage?.takeIf { it.isNotBlank() },
        ).joinToString(" · ")
}

object AndroidAutoCardMapper {
    fun fromFlutterResult(res: Any?): List<AndroidAutoCard> {
        val list = res as? List<*> ?: return emptyList()
        return list.mapNotNull { item ->
            val map = item as? Map<*, *> ?: return@mapNotNull null
            val id = map["id"]?.toString() ?: return@mapNotNull null
            val title = map["title"]?.toString() ?: return@mapNotNull null
            val subtitle = map["subtitle"]?.toString() ?: ""
            AndroidAutoCard(
                id = id,
                title = title,
                subtitle = subtitle,
                notes = map["notes"]?.toString(),
                navigationQuery = map["navigationQuery"]?.toString() ?: subtitle,
                daysSince = (map["daysSince"] as? Number)?.toInt(),
                stage = map["stage"]?.toString(),
                avatar = map["avatar"]?.toString(),
            )
        }
    }
}

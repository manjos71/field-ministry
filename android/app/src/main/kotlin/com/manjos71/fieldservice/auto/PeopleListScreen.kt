package com.manjos71.fieldservice.auto

import android.content.Intent
import android.net.Uri
import androidx.car.app.CarContext
import androidx.car.app.CarToast
import androidx.car.app.Screen
import androidx.car.app.constraints.ConstraintManager
import androidx.car.app.model.Action
import androidx.car.app.model.ActionStrip
import androidx.car.app.model.CarColor
import androidx.car.app.model.CarIcon
import androidx.car.app.model.ItemList
import androidx.car.app.model.ListTemplate
import androidx.car.app.model.Pane
import androidx.car.app.model.PaneTemplate
import androidx.car.app.model.Row
import androidx.car.app.model.Template
import androidx.core.graphics.drawable.IconCompat
import com.manjos71.fieldservice.R
import java.net.URLEncoder

enum class PeopleListType {
    INTERESTED,
    BIBLE_STUDY,
}

/** Abre o app de navegação padrão do carro (Maps/Waze) até o endereço. */
internal fun navigateTo(carContext: CarContext, item: AndroidAutoCard) {
    try {
        val query = URLEncoder.encode(item.navigationQuery, "UTF-8")
        val intent = Intent(CarContext.ACTION_NAVIGATE)
            .setData(Uri.parse("geo:0,0?q=$query"))
        carContext.startCarApp(intent)
    } catch (_: Throwable) {
        CarToast.makeText(carContext, "Nenhum app de navegação disponível", CarToast.LENGTH_LONG).show()
    }
}

internal fun carIcon(carContext: CarContext, res: Int): CarIcon =
    CarIcon.Builder(IconCompat.createWithResource(carContext, res)).build()

class PeopleListScreen(
    carContext: CarContext,
    private val type: PeopleListType,
) : Screen(carContext) {

    private var isLoading: Boolean = true
    private var requested: Boolean = false
    private var items: List<AndroidAutoCard> = emptyList()

    override fun onGetTemplate(): Template {
        if (!requested) {
            requested = true
            load()
        }

        val listBuilder = ItemList.Builder()
            .setNoItemsMessage("Nenhum registro encontrado")

        // O template limita o número de linhas enquanto o carro está em movimento.
        val limit = try {
            carContext.getCarService(ConstraintManager::class.java)
                .getContentLimit(ConstraintManager.CONTENT_LIMIT_TYPE_LIST)
        } catch (_: Throwable) {
            6
        }

        val personIcon = carIcon(carContext, R.drawable.ic_car_person)
        for (item in items.take(limit)) {
            val avatar = AvatarLoader.icon(carContext, item.avatar)
            val row = Row.Builder()
                .setTitle(item.title)
            if (avatar != null) {
                row.setImage(avatar, Row.IMAGE_TYPE_LARGE)
            } else {
                row.setImage(personIcon, Row.IMAGE_TYPE_ICON)
            }
            if (item.statusLine.isNotEmpty()) row.addText(item.statusLine)
            if (item.subtitle.isNotBlank()) row.addText(item.subtitle)
            // Toque abre o cartão da pessoa, com o botão Navegar.
            row.setBrowsable(true)
            row.setOnClickListener {
                screenManager.push(PersonCardScreen(carContext, item))
            }
            listBuilder.addItem(row.build())
        }

        val title = when (type) {
            PeopleListType.INTERESTED -> "Interessados"
            PeopleListType.BIBLE_STUDY -> "Estudos"
        }

        val refreshAction = Action.Builder()
            .setTitle("Atualizar")
            .setOnClickListener { load() }
            .build()

        val templateBuilder = ListTemplate.Builder()
            .setTitle(title)
            .setHeaderAction(Action.BACK)
            .setActionStrip(ActionStrip.Builder().addAction(refreshAction).build())

        if (isLoading) {
            templateBuilder.setLoading(true)
        } else {
            templateBuilder.setSingleList(listBuilder.build())
        }

        return templateBuilder.build()
    }

    private fun load() {
        isLoading = true
        items = emptyList()
        invalidate()

        val method = when (type) {
            PeopleListType.INTERESTED -> "getInterestedCards"
            PeopleListType.BIBLE_STUDY -> "getBibleStudyCards"
        }

        // Callback sempre na thread principal.
        AndroidAutoFlutterBridge.getInstance(carContext).fetchCards(method) { result ->
            items = result
            isLoading = false
            invalidate()
        }
    }
}

/** Cartão da pessoa (equivalente ao card da aba Cards) com botão Navegar. */
class PersonCardScreen(
    carContext: CarContext,
    private val item: AndroidAutoCard,
) : Screen(carContext) {

    override fun onGetTemplate(): Template {
        val pane = Pane.Builder()

        // Bonequinho grande ao lado do cartão (igual à aba Cards).
        val avatar = AvatarLoader.icon(carContext, item.avatar)
        if (avatar != null && carContext.carAppApiLevel >= 4) {
            pane.setImage(avatar)
        }

        if (item.statusLine.isNotEmpty()) {
            pane.addRow(
                Row.Builder()
                    .setTitle(item.statusLine)
                    .setImage(avatar ?: carIcon(carContext, R.drawable.ic_car_person), if (avatar != null) Row.IMAGE_TYPE_SMALL else Row.IMAGE_TYPE_ICON)
                    .build()
            )
        }

        pane.addRow(
            Row.Builder()
                .setTitle(item.subtitle.ifBlank { item.navigationQuery })
                .setImage(carIcon(carContext, R.drawable.ic_car_place), Row.IMAGE_TYPE_ICON)
                .build()
        )

        val notes = item.notes?.trim().orEmpty()
        if (notes.isNotEmpty()) {
            pane.addRow(Row.Builder().setTitle("Notas").addText(notes).build())
        }

        val navigate = Action.Builder()
            .setTitle("Navegar")
            .setIcon(carIcon(carContext, R.drawable.ic_car_navigate))
            .setBackgroundColor(CarColor.PRIMARY)
            .setOnClickListener { navigateTo(carContext, item) }
            .apply {
                if (carContext.carAppApiLevel >= 4) setFlags(Action.FLAG_PRIMARY)
            }
            .build()
        pane.addAction(navigate)

        return PaneTemplate.Builder(pane.build())
            .setTitle(item.title)
            .setHeaderAction(Action.BACK)
            .build()
    }
}

package app.riff.guitar

import android.app.Application
import android.content.Context
import app.riff.guitar.core.AppSettings
import app.riff.guitar.core.Localizer
import app.riff.guitar.music.SongBook
import app.riff.guitar.services.LibraryStore
import app.riff.guitar.services.SpotifyService
import app.riff.guitar.services.UpdateService
import app.riff.guitar.ui.DiscoverModel
import app.riff.guitar.ui.MetronomeModel
import kotlinx.coroutines.MainScope

class RiffApplication : Application() {
    lateinit var container: AppContainer
        private set

    override fun onCreate() {
        super.onCreate()
        container = AppContainer(this)
    }
}

class AppContainer(context: Context) {
    val scope = MainScope()
    val settings = AppSettings(context)
    val spotify = SpotifyService(context, scope)
    val library = LibraryStore(context)
    val updates = UpdateService(context)
    val discover = DiscoverModel()
    val metronome = MetronomeModel()

    init {
        Localizer.init(context, settings.language)
        SongBook.load(context)
    }
}

package com.homestandlive.app

import android.app.Application
import android.graphics.Color
import android.os.Bundle
import androidx.activity.compose.setContent
import androidx.activity.SystemBarStyle
import androidx.activity.enableEdgeToEdge
import androidx.activity.viewModels
import androidx.appcompat.app.AppCompatActivity
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import com.homestandlive.app.cast.Cast
import com.homestandlive.app.data.AppModel
import com.homestandlive.app.ui.HomestandApp
import com.homestandlive.app.ui.HomestandTheme

class HomestandApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        // Warm up Cast so device discovery is ready by the first game page.
        Cast.context(this)
    }
}

/** AppCompat (not plain ComponentActivity) so the Cast device picker can open. */
class MainActivity : AppCompatActivity() {
    private val model: AppModel by viewModels()

    override fun onCreate(savedInstanceState: Bundle?) {
        installSplashScreen()
        super.onCreate(savedInstanceState)
        // The app is always dark, so keep light status/nav bar icons even
        // when the phone is in light mode.
        enableEdgeToEdge(
            statusBarStyle = SystemBarStyle.dark(Color.TRANSPARENT),
            navigationBarStyle = SystemBarStyle.dark(Color.TRANSPARENT),
        )
        setContent {
            HomestandTheme { HomestandApp(model) }
        }
    }
}

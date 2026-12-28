package com.example.lab5

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.viewmodel.compose.viewModel
import com.example.lab5.ui.ContactNavGraph
import com.example.lab5.ui.theme.ContactAppTheme
import com.example.lab5.utils.ThemeMode
import com.example.lab5.utils.ThemePreferences
import com.example.lab5.viewmodel.ContactViewModel
import com.example.lab5.viewmodel.ContactViewModelFactory

class MainActivity : ComponentActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()

        val app = application as ContactApplication
        val viewModelFactory = ContactViewModelFactory(app.repository)

        setContent {
            var themeMode by remember {
                mutableStateOf(ThemePreferences.getThemeMode(this@MainActivity))
            }

            ContactAppTheme(themeMode = themeMode) {
                Surface(
                    modifier = Modifier.fillMaxSize(),
                    color = MaterialTheme.colorScheme.background
                ) {
                    val contactViewModel: ContactViewModel = viewModel(factory = viewModelFactory)
                    ContactNavGraph(
                        viewModel = contactViewModel,
                        themeMode = themeMode,
                        onCycleThemeMode = {
                            val next = when (themeMode) {
                                ThemeMode.SYSTEM -> ThemeMode.DARK
                                ThemeMode.DARK -> ThemeMode.LIGHT
                                ThemeMode.LIGHT -> ThemeMode.SYSTEM
                            }
                            themeMode = next
                            ThemePreferences.setThemeMode(this@MainActivity, next)
                        }
                    )
                }
            }
        }
    }
}

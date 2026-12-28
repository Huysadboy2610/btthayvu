package com.example.lab5.ui

import androidx.compose.runtime.Composable
import androidx.navigation.NavHostController
import androidx.navigation.NavType
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.rememberNavController
import androidx.navigation.navArgument
import com.example.lab5.utils.ThemeMode
import com.example.lab5.viewmodel.ContactViewModel

object ContactRoutes {
    const val MAIN = "main"
    const val ADD = "add"
    const val DETAIL = "detail/{id}"
    const val EDIT = "edit/{id}"

    fun detail(id: Int): String = "detail/$id"
    fun edit(id: Int): String = "edit/$id"
}

@Composable
fun ContactNavGraph(
    viewModel: ContactViewModel,
    themeMode: ThemeMode,
    onCycleThemeMode: () -> Unit,
    navController: NavHostController = rememberNavController()
) {
    NavHost(
        navController = navController,
        startDestination = ContactRoutes.MAIN
    ) {
        composable(ContactRoutes.MAIN) {
            MainScreen(
                viewModel = viewModel,
                themeMode = themeMode,
                onCycleThemeMode = onCycleThemeMode,
                onContactClick = { contactId ->
                    navController.navigate(ContactRoutes.detail(contactId))
                },
                onAddContactClick = {
                    navController.navigate(ContactRoutes.ADD)
                }
            )
        }

        composable(
            route = ContactRoutes.DETAIL,
            arguments = listOf(
                navArgument("id") { type = NavType.IntType }
            )
        ) { backStackEntry ->
            val contactId = backStackEntry.arguments?.getInt("id") ?: -1
            DetailScreen(
                contactId = contactId,
                viewModel = viewModel,
                onNavigateBack = { navController.popBackStack() },
                onEditClick = { id ->
                    navController.navigate(ContactRoutes.edit(id))
                }
            )
        }

        composable(ContactRoutes.ADD) {
            AddContactScreen(
                viewModel = viewModel,
                onNavigateBack = { navController.popBackStack() }
            )
        }

        composable(
            route = ContactRoutes.EDIT,
            arguments = listOf(
                navArgument("id") { type = NavType.IntType }
            )
        ) { backStackEntry ->
            val contactId = backStackEntry.arguments?.getInt("id") ?: -1
            EditContactScreen(
                contactId = contactId,
                viewModel = viewModel,
                onNavigateBack = { navController.popBackStack() }
            )
        }
    }
}

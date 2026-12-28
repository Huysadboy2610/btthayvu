package com.example.lab5.ui

import android.content.ActivityNotFoundException
import androidx.activity.compose.BackHandler
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.livedata.observeAsState
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import com.example.lab5.data.entity.Contact
import com.example.lab5.data.entity.ContactGroup
import com.example.lab5.ui.components.ContactForm
import com.example.lab5.utils.CameraHelper
import com.example.lab5.utils.ContactValidationResult
import com.example.lab5.utils.ContactValidator
import com.example.lab5.viewmodel.ContactAction
import com.example.lab5.viewmodel.ContactViewModel
import com.example.lab5.viewmodel.OperationResult
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun EditContactScreen(
    contactId: Int,
    viewModel: ContactViewModel,
    onNavigateBack: () -> Unit
) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val snackbarHostState = remember { SnackbarHostState() }

    val contact by viewModel.getContactById(contactId).observeAsState()
    val isSaving by viewModel.isSaving.observeAsState(false)
    val operationResult by viewModel.operationResult.observeAsState()

    var isInitialized by rememberSaveable(contactId) { mutableStateOf(false) }
    var fullName by rememberSaveable(contactId) { mutableStateOf("") }
    var phoneNumber by rememberSaveable(contactId) { mutableStateOf("") }
    var email by rememberSaveable(contactId) { mutableStateOf("") }
    var address by rememberSaveable(contactId) { mutableStateOf("") }
    var notes by rememberSaveable(contactId) { mutableStateOf("") }
    var contactGroup by rememberSaveable(contactId) { mutableStateOf(ContactGroup.GENERAL.label) }
    var isFavorite by rememberSaveable(contactId) { mutableStateOf(false) }

    // Keep original persisted avatar untouched until DB update succeeds
    var originalAvatarPath by rememberSaveable(contactId) { mutableStateOf<String?>(null) }
    var pendingAvatarPath by rememberSaveable(contactId) { mutableStateOf<String?>(null) }
    var tempCapturePath by rememberSaveable(contactId) { mutableStateOf<String?>(null) }

    var validationResult by remember { mutableStateOf(ContactValidationResult()) }
    var duplicateContactName by remember { mutableStateOf<String?>(null) }

    LaunchedEffect(contact) {
        val loaded = contact
        if (loaded != null && !isInitialized) {
            fullName = loaded.fullName
            phoneNumber = loaded.phoneNumber
            email = loaded.email
            address = loaded.address
            notes = loaded.notes
            contactGroup = loaded.contactGroup
            isFavorite = loaded.isFavorite
            originalAvatarPath = loaded.avatarPath
            pendingAvatarPath = loaded.avatarPath
            isInitialized = true
        }
    }

    val takePictureLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.TakePicture()
    ) { success ->
        val capturedPath = tempCapturePath
        tempCapturePath = null
        if (success && CameraHelper.isValidAvatarFile(capturedPath)) {
            val previousPending = pendingAvatarPath
            pendingAvatarPath = capturedPath
            // Delete any earlier temporary unsaved photo, never the original persisted avatar
            if (previousPending != null &&
                previousPending != originalAvatarPath &&
                previousPending != capturedPath
            ) {
                CameraHelper.deleteAvatarFile(context, previousPending)
            }
        } else {
            // Cancelled or failed capture: remove temp file and keep old/previous avatar
            CameraHelper.deleteAvatarFile(context, capturedPath)
        }
    }

    val pickGalleryLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.PickVisualMedia()
    ) { uri ->
        if (uri != null) {
            scope.launch {
                CameraHelper.copyUriToAvatarFile(context, uri)
                    .onSuccess { newPath ->
                        val previousPending = pendingAvatarPath
                        pendingAvatarPath = newPath
                        if (previousPending != null &&
                            previousPending != originalAvatarPath &&
                            previousPending != newPath
                        ) {
                            CameraHelper.deleteAvatarFile(context, previousPending)
                        }
                    }
                    .onFailure { error ->
                        snackbarHostState.showSnackbar(
                            "Could not load image: ${error.localizedMessage ?: "Storage error"}"
                        )
                    }
            }
        }
    }

    fun handleCancelAndBack() {
        CameraHelper.deleteAvatarFile(context, tempCapturePath)
        if (pendingAvatarPath != originalAvatarPath) {
            CameraHelper.deleteAvatarFile(context, pendingAvatarPath)
        }
        tempCapturePath = null
        onNavigateBack()
    }

    fun launchCamera() {
        val file = CameraHelper.createAvatarFile(context).getOrElse { error ->
            scope.launch {
                snackbarHostState.showSnackbar(
                    "Unable to prepare photo storage: ${error.localizedMessage ?: "Storage error"}"
                )
            }
            return
        }

        val uri = CameraHelper.getContentUri(context, file).getOrElse { error ->
            CameraHelper.deleteAvatarFile(context, file.absolutePath)
            scope.launch {
                snackbarHostState.showSnackbar(
                    "Unable to create photo URI: ${error.localizedMessage ?: "FileProvider error"}"
                )
            }
            return
        }

        tempCapturePath = file.absolutePath
        try {
            takePictureLauncher.launch(uri)
        } catch (_: ActivityNotFoundException) {
            CameraHelper.deleteAvatarFile(context, file.absolutePath)
            tempCapturePath = null
            scope.launch {
                snackbarHostState.showSnackbar("No camera app available on this device")
            }
        } catch (_: SecurityException) {
            CameraHelper.deleteAvatarFile(context, file.absolutePath)
            tempCapturePath = null
            scope.launch {
                snackbarHostState.showSnackbar("Camera permission denied or unavailable")
            }
        } catch (e: Exception) {
            CameraHelper.deleteAvatarFile(context, file.absolutePath)
            tempCapturePath = null
            scope.launch {
                snackbarHostState.showSnackbar(
                    "Failed to open camera: ${e.localizedMessage ?: "Unknown error"}"
                )
            }
        }
    }

    fun performUpdate() {
        val existing = contact ?: return
        // Preserve the existing primary key ID so Room updates instead of creating a new row
        val updated = Contact(
            id = existing.id,
            fullName = fullName.trim(),
            phoneNumber = phoneNumber.trim(),
            email = email.trim(),
            address = address.trim(),
            notes = notes.trim(),
            avatarPath = pendingAvatarPath,
            isFavorite = isFavorite,
            contactGroup = contactGroup
        )
        val oldPathToClean = if (originalAvatarPath != pendingAvatarPath) originalAvatarPath else null
        viewModel.updateContact(updated) {
            CameraHelper.deleteAvatarFile(context, oldPathToClean)
        }
    }

    fun validateAndSave() {
        val result = ContactValidator.validate(fullName, phoneNumber, email)
        validationResult = result
        if (!result.isValid) return

        viewModel.checkDuplicatePhone(phoneNumber.trim(), excludeId = contactId) { existing ->
            if (existing != null) {
                duplicateContactName = existing.fullName
            } else {
                performUpdate()
            }
        }
    }

    BackHandler(enabled = !isSaving) {
        handleCancelAndBack()
    }

    LaunchedEffect(operationResult) {
        when (val result = operationResult) {
            is OperationResult.Success -> {
                if (result.action == ContactAction.UPDATE) {
                    viewModel.consumeOperationResult()
                    onNavigateBack()
                }
            }
            is OperationResult.Error -> {
                snackbarHostState.showSnackbar(result.message)
                viewModel.consumeOperationResult()
            }
            null -> Unit
        }
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text("Edit Contact") },
                navigationIcon = {
                    IconButton(
                        onClick = { handleCancelAndBack() },
                        enabled = !isSaving
                    ) {
                        Icon(
                            imageVector = Icons.AutoMirrored.Filled.ArrowBack,
                            contentDescription = "Back"
                        )
                    }
                },
                actions = {
                    TextButton(
                        onClick = { validateAndSave() },
                        enabled = isInitialized && !isSaving
                    ) {
                        Text("Update")
                    }
                }
            )
        },
        snackbarHost = { SnackbarHost(snackbarHostState) }
    ) { innerPadding ->
        if (!isInitialized) {
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(innerPadding),
                contentAlignment = Alignment.Center
            ) {
                CircularProgressIndicator()
            }
        } else {
            ContactForm(
                fullName = fullName,
                onFullNameChange = {
                    fullName = it
                    if (validationResult.fullNameError != null) {
                        validationResult = validationResult.copy(fullNameError = null)
                    }
                },
                phoneNumber = phoneNumber,
                onPhoneNumberChange = {
                    phoneNumber = it
                    if (validationResult.phoneNumberError != null) {
                        validationResult = validationResult.copy(phoneNumberError = null)
                    }
                },
                email = email,
                onEmailChange = {
                    email = it
                    if (validationResult.emailError != null) {
                        validationResult = validationResult.copy(emailError = null)
                    }
                },
                address = address,
                onAddressChange = { address = it },
                notes = notes,
                onNotesChange = { notes = it },
                contactGroup = contactGroup,
                onContactGroupChange = { contactGroup = it },
                isFavorite = isFavorite,
                onIsFavoriteChange = { isFavorite = it },
                avatarPath = pendingAvatarPath,
                validationResult = validationResult,
                isSaving = isSaving,
                submitLabel = "Update Contact",
                onTakePhotoClick = { launchCamera() },
                onPickGalleryClick = {
                    try {
                        pickGalleryLauncher.launch(
                            PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly)
                        )
                    } catch (_: Exception) {
                        scope.launch {
                            snackbarHostState.showSnackbar("Unable to open photo gallery")
                        }
                    }
                },
                onRemovePhotoClick = {
                    if (pendingAvatarPath != originalAvatarPath) {
                        CameraHelper.deleteAvatarFile(context, pendingAvatarPath)
                    }
                    pendingAvatarPath = null
                },
                onSubmitClick = { validateAndSave() },
                modifier = Modifier.padding(innerPadding)
            )
        }
    }

    duplicateContactName?.let { existingName ->
        AlertDialog(
            onDismissRequest = { duplicateContactName = null },
            title = { Text("Duplicate Phone Number") },
            text = {
                Text(
                    "\"$existingName\" already uses ${phoneNumber.trim()}. " +
                        "Do you still want to update this contact?"
                )
            },
            confirmButton = {
                TextButton(
                    onClick = {
                        duplicateContactName = null
                        performUpdate()
                    }
                ) {
                    Text("Update Anyway")
                }
            },
            dismissButton = {
                TextButton(onClick = { duplicateContactName = null }) {
                    Text("Cancel")
                }
            }
        )
    }
}

# LAB 5.2 – Contact App V2 (Jetpack Compose)

A native Android contact management application built with **Jetpack Compose**, **Kotlin**, **Room**, **LiveData**, **ViewModel (MVVM)**, **Navigation Compose**, and **FileProvider Camera Capture**.

## Features Implemented

### Core Requirements (Tasks 1–6)
- **4-Screen Navigation Flow (`ContactNavGraph`)**:
  - `main` (`MainScreen`): Observable contact list with search, filters, sorting, and Add FAB.
  - `detail/{id}` (`DetailScreen`): Displays selected contact by ID with Call, SMS, Email, Edit, and Delete actions.
  - `add` (`AddContactScreen`): Validated form with camera/gallery avatar capture and persistent Room insert.
  - `edit/{id}` (`EditContactScreen`): Loads existing contact by ID and updates in place without creating duplicates.
- **Room Local Database**:
  - Database name: `contact_database`, table: `contacts` (`Contact` entity).
  - Application-scoped singleton (`ContactDatabase.getDatabase(applicationContext)`) without `allowMainThreadQueries()`.
  - Phone numbers stored as `String` to preserve leading zeros (e.g., `0912345678`).
- **DAO & Asynchronous CRUD (`ContactDao`)**:
  - `@Insert`, `@Update`, `@Delete`, `getAllContacts()`, `getById(id)`, and parameterized `searchContacts(query)` by full name or phone number.
- **MVVM Architecture**:
  - UI communicates exclusively with `ContactViewModel` (never directly with `ContactDao`).
  - `ContactRepository` abstracts DAO operations; `ContactViewModelFactory` provides dependency injection.
  - Room returns `LiveData`, observed in Compose via `observeAsState()`, so any insert/update/delete automatically refreshes the UI.
  - Navigation only triggers after confirmed success via consumable `OperationResult` events, preventing duplicate writes on configuration changes.
- **Camera Avatar Capture & Persistent Storage (`CameraHelper`)**:
  - Creates unique JPEG files inside `filesDir/avatars/` and shares secure content URIs via `FileProvider` (`exported="false"`, `grantUriPermissions="true"`, `res/xml/file_paths.xml`).
  - Pending photo paths survive screen rotation (`rememberSaveable`), unused temporary files are deleted on cancel/back, and existing avatars are preserved when camera capture is cancelled.
- **Search, Validation & External Apps**:
  - Parameterized DAO search by name or phone number.
  - Input validation for required full name, valid phone number, and optional email format.
  - Delete confirmation `AlertDialog`.
  - Safe external app intents (`ACTION_DIAL` for `tel:`, `ACTION_SENDTO` for `smsto:` and `mailto:`) with `ActivityNotFoundException` handling.

### Additional Extensions (Task 7)
1. **Favorites**: Toggle favorite star directly from the contact list or detail screen, plus a dedicated **Favorites** filter chip.
2. **Contact Groups**: Assign contacts to groups (`General`, `Family`, `Friends`, `Work`) and filter the list by group.
3. **Sorting**: Sort contacts by **Name (A–Z)**, **Name (Z–A)**, or **Favorites First**.
4. **Gallery Avatar Picker**: Pick an avatar from the device gallery (`PickVisualMedia`) copied safely into `filesDir/avatars/` alongside camera capture.
5. **Dark Mode Toggle**: Cycle between System, Dark, and Light themes from the top bar, persisted via `SharedPreferences`.
6. **Duplicate Phone Detection**: Warns when saving a phone number that already belongs to another contact.

## Architecture Diagram

```mermaid
flowchart TB
    UI["Jetpack Compose Screens\n(Main, Detail, Add, Edit)"]
    VM["ContactViewModel\n(LiveData, viewModelScope)"]
    Repo["ContactRepository"]
    DAO["ContactDao\n(SQLite CRUD + Search)"]
    DB[("Room Database\ncontact_database / contacts")]
    Cam["CameraHelper & FileProvider\n(filesDir/avatars)"]

    UI -->|"User actions (CRUD, search, filter)"| VM
    VM -->|"LiveData<List<Contact>> / LiveData<Contact?>"| UI
    VM --> Repo
    Repo --> DAO
    DAO --> DB
    DB -->|"Observable LiveData updates"| DAO
    UI <-->|"TakePicture / PickVisualMedia"| Cam
```

## Project Structure

```text
app/src/main/java/com/example/lab5/
├── ContactApplication.kt
├── MainActivity.kt
├── data/
│   ├── entity/Contact.kt
│   ├── dao/ContactDao.kt
│   ├── database/ContactDatabase.kt
│   └── repository/ContactRepository.kt
├── viewmodel/
│   └── ContactViewModel.kt
├── ui/
│   ├── ContactNavGraph.kt
│   ├── ContactItem.kt
│   ├── MainScreen.kt
│   ├── DetailScreen.kt
│   ├── AddContactScreen.kt
│   ├── EditContactScreen.kt
│   ├── components/
│   │   ├── ContactAvatar.kt
│   │   └── ContactForm.kt
│   └── theme/
│       ├── Color.kt
│       ├── Type.kt
│       └── Theme.kt
└── utils/
    ├── CameraHelper.kt
    ├── ContactValidator.kt
    └── ThemePreferences.kt
```

## Setup & Running

1. Open the project in Android Studio.
2. Allow Gradle Sync to finish (uses Kotlin, KSP, Room, Navigation Compose, and Material 3).
3. Run the `app` configuration on an Android emulator or physical device (minSdk 29).
4. To inspect the database live during demo:
   - Go to **View → Tool Windows → App Inspection → Database Inspector**.
   - Select the running `com.example.lab5` process and inspect the `contacts` table before and after CRUD operations.

## How Room & LiveData Update the UI

1. `ContactDao` queries (`getAllContacts()`, `getById(id)`, `searchContacts(query)`) return `LiveData`.
2. `ContactViewModel` exposes reactive `LiveData` streams (combining Room queries via `switchMap` and `MediatorLiveData`) while executing all database writes (`insert`, `update`, `delete`, `toggleFavorite`) off the main thread on `Dispatchers.IO`.
3. Compose screens observe `LiveData` with `.observeAsState()`.
4. Whenever a row in the `contacts` table changes, Room invalidates active queries on a background thread and pushes the updated snapshot through `LiveData` to the main thread, triggering automatic recomposition of only the affected UI nodes.

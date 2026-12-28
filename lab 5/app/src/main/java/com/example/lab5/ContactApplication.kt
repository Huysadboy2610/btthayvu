package com.example.lab5

import android.app.Application
import com.example.lab5.data.database.ContactDatabase
import com.example.lab5.data.repository.ContactRepository

class ContactApplication : Application() {

    val database: ContactDatabase by lazy {
        ContactDatabase.getDatabase(this)
    }

    val repository: ContactRepository by lazy {
        ContactRepository(database.contactDao())
    }
}

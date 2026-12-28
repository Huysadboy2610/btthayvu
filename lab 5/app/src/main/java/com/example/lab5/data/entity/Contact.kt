package com.example.lab5.data.entity

import androidx.room.Entity
import androidx.room.PrimaryKey

enum class ContactGroup(val label: String) {
    GENERAL("General"),
    FAMILY("Family"),
    FRIENDS("Friends"),
    WORK("Work")
}

@Entity(tableName = "contacts")
data class Contact(
    @PrimaryKey(autoGenerate = true)
    val id: Int = 0,
    val fullName: String,
    val phoneNumber: String,
    val email: String = "",
    val address: String = "",
    val notes: String = "",
    val avatarPath: String? = null,
    val isFavorite: Boolean = false,
    val contactGroup: String = ContactGroup.GENERAL.label
)

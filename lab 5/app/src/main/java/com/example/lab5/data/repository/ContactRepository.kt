package com.example.lab5.data.repository

import androidx.lifecycle.LiveData
import com.example.lab5.data.dao.ContactDao
import com.example.lab5.data.entity.Contact

class ContactRepository(private val dao: ContactDao) {

    val allContacts: LiveData<List<Contact>> = dao.getAllContacts()

    fun getById(id: Int): LiveData<Contact?> = dao.getById(id)

    fun searchContacts(query: String): LiveData<List<Contact>> = dao.searchContacts(query)

    suspend fun insert(contact: Contact): Long = dao.insert(contact)

    suspend fun update(contact: Contact): Int = dao.update(contact)

    suspend fun delete(contact: Contact): Int = dao.delete(contact)

    suspend fun toggleFavorite(id: Int, isFavorite: Boolean) = dao.updateFavorite(id, isFavorite)

    suspend fun findByPhoneNumber(phoneNumber: String, excludeId: Int = -1): Contact? =
        dao.findByPhoneNumber(phoneNumber, excludeId)
}

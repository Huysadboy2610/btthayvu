package com.example.lab5.data.dao

import androidx.lifecycle.LiveData
import androidx.room.Dao
import androidx.room.Delete
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Update
import com.example.lab5.data.entity.Contact

@Dao
interface ContactDao {

    @Insert(onConflict = OnConflictStrategy.ABORT)
    suspend fun insert(contact: Contact): Long

    @Update
    suspend fun update(contact: Contact): Int

    @Delete
    suspend fun delete(contact: Contact): Int

    @Query("SELECT * FROM contacts ORDER BY fullName COLLATE NOCASE ASC")
    fun getAllContacts(): LiveData<List<Contact>>

    @Query("SELECT * FROM contacts WHERE id = :id")
    fun getById(id: Int): LiveData<Contact?>

    @Query(
        """
        SELECT * FROM contacts
        WHERE fullName LIKE '%' || :query || '%'
           OR phoneNumber LIKE '%' || :query || '%'
        ORDER BY fullName COLLATE NOCASE ASC
        """
    )
    fun searchContacts(query: String): LiveData<List<Contact>>

    @Query("UPDATE contacts SET isFavorite = :isFavorite WHERE id = :id")
    suspend fun updateFavorite(id: Int, isFavorite: Boolean)

    @Query("SELECT * FROM contacts WHERE phoneNumber = :phoneNumber AND id != :excludeId LIMIT 1")
    suspend fun findByPhoneNumber(phoneNumber: String, excludeId: Int = -1): Contact?
}

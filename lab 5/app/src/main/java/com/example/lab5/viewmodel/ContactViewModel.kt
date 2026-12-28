package com.example.lab5.viewmodel

import androidx.lifecycle.LiveData
import androidx.lifecycle.MediatorLiveData
import androidx.lifecycle.MutableLiveData
import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.switchMap
import androidx.lifecycle.viewModelScope
import com.example.lab5.data.entity.Contact
import com.example.lab5.data.repository.ContactRepository
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

enum class SortOrder(val label: String) {
    NAME_ASC("Name (A–Z)"),
    NAME_DESC("Name (Z–A)"),
    FAVORITES_FIRST("Favorites First")
}

enum class ContactAction {
    ADD,
    UPDATE,
    DELETE
}

sealed interface OperationResult {
    data class Success(
        val action: ContactAction,
        val message: String,
        val contactId: Int? = null
    ) : OperationResult

    data class Error(val message: String) : OperationResult
}

class ContactViewModel(
    private val repository: ContactRepository
) : ViewModel() {

    companion object {
        const val FILTER_ALL = "All"
        const val FILTER_FAVORITES = "Favorites"
    }

    private val _searchQuery = MutableLiveData("")
    val searchQuery: LiveData<String> = _searchQuery

    private val _sortOrder = MutableLiveData(SortOrder.NAME_ASC)
    val sortOrder: LiveData<SortOrder> = _sortOrder

    private val _selectedFilter = MutableLiveData(FILTER_ALL)
    val selectedFilter: LiveData<String> = _selectedFilter

    private val _isSaving = MutableLiveData(false)
    val isSaving: LiveData<Boolean> = _isSaving

    private val _operationResult = MutableLiveData<OperationResult?>(null)
    val operationResult: LiveData<OperationResult?> = _operationResult

    // Parameterized DAO query driven reactively by searchQuery
    private val queriedContacts: LiveData<List<Contact>> = _searchQuery.switchMap { query ->
        val trimmed = query.trim()
        if (trimmed.isEmpty()) {
            repository.allContacts
        } else {
            repository.searchContacts(trimmed)
        }
    }

    // Combined observable contacts list applying filter and sorting on top of DAO query results
    val contacts: LiveData<List<Contact>> = MediatorLiveData<List<Contact>>().apply {
        fun updateList() {
            val source = queriedContacts.value.orEmpty()
            val filter = _selectedFilter.value ?: FILTER_ALL
            val sort = _sortOrder.value ?: SortOrder.NAME_ASC

            val filtered = when (filter) {
                FILTER_ALL -> source
                FILTER_FAVORITES -> source.filter { it.isFavorite }
                else -> source.filter { it.contactGroup.equals(filter, ignoreCase = true) }
            }

            val sorted = when (sort) {
                SortOrder.NAME_ASC -> filtered.sortedBy { it.fullName.lowercase() }
                SortOrder.NAME_DESC -> filtered.sortedByDescending { it.fullName.lowercase() }
                SortOrder.FAVORITES_FIRST -> filtered.sortedWith(
                    compareByDescending<Contact> { it.isFavorite }
                        .thenBy { it.fullName.lowercase() }
                )
            }
            value = sorted
        }

        addSource(queriedContacts) { updateList() }
        addSource(_selectedFilter) { updateList() }
        addSource(_sortOrder) { updateList() }
    }

    fun getContactById(id: Int): LiveData<Contact?> = repository.getById(id)

    fun setSearchQuery(query: String) {
        if (_searchQuery.value != query) {
            _searchQuery.value = query
        }
    }

    fun setSortOrder(order: SortOrder) {
        if (_sortOrder.value != order) {
            _sortOrder.value = order
        }
    }

    fun setSelectedFilter(filter: String) {
        if (_selectedFilter.value != filter) {
            _selectedFilter.value = filter
        }
    }

    fun checkDuplicatePhone(
        phoneNumber: String,
        excludeId: Int = -1,
        onResult: (Contact?) -> Unit
    ) {
        val trimmed = phoneNumber.trim()
        if (trimmed.isEmpty()) {
            onResult(null)
            return
        }
        viewModelScope.launch {
            val duplicate = withContext(Dispatchers.IO) {
                repository.findByPhoneNumber(trimmed, excludeId)
            }
            onResult(duplicate)
        }
    }

    fun addContact(contact: Contact) {
        if (_isSaving.value == true) return
        _isSaving.value = true
        viewModelScope.launch {
            try {
                val insertedId = withContext(Dispatchers.IO) {
                    repository.insert(contact)
                }
                _operationResult.value = OperationResult.Success(
                    action = ContactAction.ADD,
                    message = "Contact added",
                    contactId = insertedId.toInt()
                )
            } catch (e: Exception) {
                _operationResult.value = OperationResult.Error(
                    message = "Failed to add contact: ${e.localizedMessage ?: "Unknown error"}"
                )
            } finally {
                _isSaving.value = false
            }
        }
    }

    fun updateContact(
        contact: Contact,
        onSavedCleanupOldAvatar: (() -> Unit)? = null
    ) {
        if (_isSaving.value == true) return
        _isSaving.value = true
        viewModelScope.launch {
            try {
                val rowsUpdated = withContext(Dispatchers.IO) {
                    repository.update(contact)
                }
                if (rowsUpdated > 0) {
                    withContext(Dispatchers.IO) {
                        onSavedCleanupOldAvatar?.invoke()
                    }
                    _operationResult.value = OperationResult.Success(
                        action = ContactAction.UPDATE,
                        message = "Contact updated",
                        contactId = contact.id
                    )
                } else {
                    _operationResult.value = OperationResult.Error(
                        message = "Contact could not be found to update"
                    )
                }
            } catch (e: Exception) {
                _operationResult.value = OperationResult.Error(
                    message = "Failed to update contact: ${e.localizedMessage ?: "Unknown error"}"
                )
            } finally {
                _isSaving.value = false
            }
        }
    }

    fun deleteContact(
        contact: Contact,
        onDeletedCleanupAvatar: (() -> Unit)? = null
    ) {
        if (_isSaving.value == true) return
        _isSaving.value = true
        viewModelScope.launch {
            try {
                val rowsDeleted = withContext(Dispatchers.IO) {
                    repository.delete(contact)
                }
                if (rowsDeleted > 0) {
                    withContext(Dispatchers.IO) {
                        onDeletedCleanupAvatar?.invoke()
                    }
                    _operationResult.value = OperationResult.Success(
                        action = ContactAction.DELETE,
                        message = "Contact deleted",
                        contactId = contact.id
                    )
                } else {
                    _operationResult.value = OperationResult.Error(
                        message = "Contact could not be deleted"
                    )
                }
            } catch (e: Exception) {
                _operationResult.value = OperationResult.Error(
                    message = "Failed to delete contact: ${e.localizedMessage ?: "Unknown error"}"
                )
            } finally {
                _isSaving.value = false
            }
        }
    }

    fun toggleFavorite(contact: Contact) {
        viewModelScope.launch(Dispatchers.IO) {
            runCatching {
                repository.toggleFavorite(contact.id, !contact.isFavorite)
            }
        }
    }

    fun consumeOperationResult() {
        _operationResult.value = null
    }
}

class ContactViewModelFactory(
    private val repository: ContactRepository
) : ViewModelProvider.Factory {

    @Suppress("UNCHECKED_CAST")
    override fun <T : ViewModel> create(modelClass: Class<T>): T {
        if (modelClass.isAssignableFrom(ContactViewModel::class.java)) {
            return ContactViewModel(repository) as T
        }
        throw IllegalArgumentException("Unknown ViewModel class: ${modelClass.name}")
    }
}

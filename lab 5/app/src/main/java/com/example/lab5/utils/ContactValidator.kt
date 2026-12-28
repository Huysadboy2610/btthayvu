package com.example.lab5.utils

data class ContactValidationResult(
    val fullNameError: String? = null,
    val phoneNumberError: String? = null,
    val emailError: String? = null
) {
    val isValid: Boolean
        get() = fullNameError == null && phoneNumberError == null && emailError == null
}

object ContactValidator {

    private val PHONE_ALLOWED_REGEX = Regex("^[+]?[0-9\\s\\-()]+$")
    private val EMAIL_REGEX = Regex(
        "^[A-Za-z0-9+_.-]+@[A-Za-z0-9-]+(\\.[A-Za-z0-9-]+)+$"
    )

    fun validate(
        fullName: String,
        phoneNumber: String,
        email: String
    ): ContactValidationResult {
        val trimmedName = fullName.trim()
        val trimmedPhone = phoneNumber.trim()
        val trimmedEmail = email.trim()

        val nameError = when {
            trimmedName.isEmpty() -> "Full name is required"
            trimmedName.length > 100 -> "Full name is too long (max 100 characters)"
            else -> null
        }

        val digitCount = trimmedPhone.count { it.isDigit() }
        val phoneError = when {
            trimmedPhone.isEmpty() -> "Phone number is required"
            !PHONE_ALLOWED_REGEX.matches(trimmedPhone) -> "Phone number contains invalid characters"
            digitCount < 3 || digitCount > 15 -> "Phone number must have 3 to 15 digits"
            else -> null
        }

        val emailError = when {
            trimmedEmail.isNotEmpty() && !EMAIL_REGEX.matches(trimmedEmail) ->
                "Please enter a valid email address"
            else -> null
        }

        return ContactValidationResult(
            fullNameError = nameError,
            phoneNumberError = phoneError,
            emailError = emailError
        )
    }
}

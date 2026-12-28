package com.example.lab5

import com.example.lab5.utils.ContactValidator
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class ContactValidatorTest {

    @Test
    fun validContactWithLeadingZeroPhone_passesValidation() {
        val result = ContactValidator.validate(
            fullName = "Nguyen Van An",
            phoneNumber = "0912345678",
            email = "an.nguyen@example.com"
        )
        assertTrue(result.isValid)
        assertNull(result.fullNameError)
        assertNull(result.phoneNumberError)
        assertNull(result.emailError)
    }

    @Test
    fun emptyFullName_returnsNameError() {
        val result = ContactValidator.validate(
            fullName = "   ",
            phoneNumber = "0912345678",
            email = ""
        )
        assertFalse(result.isValid)
        assertNotNull(result.fullNameError)
        assertNull(result.phoneNumberError)
        assertNull(result.emailError)
    }

    @Test
    fun emptyOrInvalidPhone_returnsPhoneError() {
        val emptyResult = ContactValidator.validate(
            fullName = "Tran Binh",
            phoneNumber = "",
            email = ""
        )
        assertFalse(emptyResult.isValid)
        assertNotNull(emptyResult.phoneNumberError)

        val alphaResult = ContactValidator.validate(
            fullName = "Tran Binh",
            phoneNumber = "0912abc",
            email = ""
        )
        assertFalse(alphaResult.isValid)
        assertNotNull(alphaResult.phoneNumberError)
    }

    @Test
    fun optionalBlankEmail_isValid_invalidEmail_fails() {
        val blankEmail = ContactValidator.validate(
            fullName = "Le Minh",
            phoneNumber = "+84 905 123 456",
            email = ""
        )
        assertTrue(blankEmail.isValid)

        val badEmail = ContactValidator.validate(
            fullName = "Le Minh",
            phoneNumber = "0905123456",
            email = "not-an-email"
        )
        assertFalse(badEmail.isValid)
        assertNotNull(badEmail.emailError)
    }
}

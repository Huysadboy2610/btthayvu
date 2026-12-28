package com.example.lab5.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Person
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import coil3.compose.AsyncImage
import com.example.lab5.utils.CameraHelper
import java.io.File
import kotlin.math.abs

private val AvatarPalette = listOf(
    Color(0xFF1565C0),
    Color(0xFF00838F),
    Color(0xFF2E7D32),
    Color(0xFF6A1B9A),
    Color(0xFFC62828),
    Color(0xFFEF6C00),
    Color(0xFF283593),
    Color(0xFF00695C)
)

@Composable
fun ContactAvatar(
    fullName: String,
    avatarPath: String?,
    size: Dp = 52.dp,
    modifier: Modifier = Modifier
) {
    val hasValidFile = remember(avatarPath) {
        CameraHelper.isValidAvatarFile(avatarPath)
    }

    val initials = remember(fullName) {
        val parts = fullName.trim().split(Regex("\\s+")).filter { it.isNotEmpty() }
        when {
            parts.isEmpty() -> ""
            parts.size == 1 -> parts[0].take(1).uppercase()
            else -> "${parts.first().first()}${parts.last().first()}".uppercase()
        }
    }

    val backgroundColor = remember(fullName) {
        if (fullName.isBlank()) {
            AvatarPalette.first()
        } else {
            AvatarPalette[abs(fullName.trim().lowercase().hashCode()) % AvatarPalette.size]
        }
    }

    Box(
        modifier = modifier
            .size(size)
            .clip(CircleShape)
            .background(backgroundColor)
            .border(
                width = 1.dp,
                color = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.5f),
                shape = CircleShape
            ),
        contentAlignment = Alignment.Center
    ) {
        if (hasValidFile && avatarPath != null) {
            AsyncImage(
                model = File(avatarPath),
                contentDescription = if (fullName.isNotBlank()) "$fullName avatar" else "Contact avatar",
                contentScale = ContentScale.Crop,
                modifier = Modifier.fillMaxSize()
            )
        } else if (initials.isNotEmpty()) {
            Text(
                text = initials,
                color = Color.White,
                fontWeight = FontWeight.SemiBold,
                fontSize = (size.value * 0.36f).sp
            )
        } else {
            Icon(
                imageVector = Icons.Default.Person,
                contentDescription = "Default contact avatar",
                tint = Color.White,
                modifier = Modifier.size(size * 0.55f)
            )
        }
    }
}

package com.citadel.glassplayer.ui.components

import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

@Composable
fun LiquidBackground() {
    val transition = rememberInfiniteTransition(label = "liquid_blobs")
    val animOffset by transition.animateFloat(
        initialValue = -50f,
        targetValue = 60f,
        animationSpec = infiniteRepeatable(
            animation = tween(durationMillis = 8000, easing = FastOutSlowInEasing),
            repeatMode = RepeatMode.Reverse
        ),
        label = "blob_float"
    )

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(
                Brush.verticalGradient(
                    colors = listOf(
                        Color(0xFF0F172A), // Slate 900
                        Color(0xFF020617)  // Slate 950
                    )
                )
            )
    ) {
        Canvas(modifier = Modifier.fillMaxSize()) {
            val width = size.width
            val height = size.height

            // Mor / İndigo Küre
            drawCircle(
                brush = Brush.radialGradient(
                    colors = listOf(Color(0x999333EA), Color(0x334F46E5), Color.Transparent),
                    center = Offset(width * 0.25f + animOffset, height * 0.2f - animOffset),
                    radius = 350f
                ),
                radius = 350f,
                center = Offset(width * 0.25f + animOffset, height * 0.2f - animOffset)
            )

            // Cam Göbeği / Turkuaz Küre
            drawCircle(
                brush = Brush.radialGradient(
                    colors = listOf(Color(0xAA06B6D4), Color(0x440284C7), Color.Transparent),
                    center = Offset(width * 0.8f - animOffset, height * 0.65f + animOffset),
                    radius = 380f
                ),
                radius = 380f,
                center = Offset(width * 0.8f - animOffset, height * 0.65f + animOffset)
            )

            // Pembe / Turuncu Vurgu
            drawCircle(
                brush = Brush.radialGradient(
                    colors = listOf(Color(0x88EC4899), Color(0x22F97316), Color.Transparent),
                    center = Offset(width * 0.4f - animOffset * 0.5f, height * 0.85f),
                    radius = 300f
                ),
                radius = 300f,
                center = Offset(width * 0.4f - animOffset * 0.5f, height * 0.85f)
            )
        }
    }
}

fun Modifier.liquidGlass(
    shape: Shape = RoundedCornerShape(24.dp),
    backgroundColor: Color = Color.White.copy(alpha = 0.08f),
    borderColor: Color = Color.White.copy(alpha = 0.22f),
    elevation: Dp = 10.dp
): Modifier = this
    .shadow(elevation = elevation, shape = shape, spotColor = Color.Black.copy(alpha = 0.4f))
    .clip(shape)
    .background(backgroundColor)
    .border(
        width = 1.dp,
        brush = Brush.linearGradient(
            colors = listOf(
                borderColor,
                Color.White.copy(alpha = 0.06f),
                Color(0x3306B6D4),
                Color.White.copy(alpha = 0.04f)
            )
        ),
        shape = shape
    )

fun Modifier.liquidGlassCircle(
    borderColor: Color = Color.White.copy(alpha = 0.3f)
): Modifier = this.liquidGlass(
    shape = CircleShape,
    backgroundColor = Color.White.copy(alpha = 0.1f),
    borderColor = borderColor,
    elevation = 8.dp
)

package com.jiti.assistant

import android.app.Activity
import android.os.Bundle
import android.widget.TextView

class MainActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val status = TextView(this).apply {
            text = "Jiti\n\nIndependent Android foundation\n\nMCP gateway: not configured"
            textSize = 20f
            setPadding(32, 48, 32, 32)
        }
        setContentView(status)
    }
}

package com.example.peace_lock

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val CHANNEL = "peace_lock/channel"

    override fun configureFlutterEngine(
        flutterEngine: FlutterEngine
    ) {

        super.configureFlutterEngine(
            flutterEngine
        )

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).setMethodCallHandler { call, result ->

            when (call.method) {

                "testConnection" -> {
                    result.success(
                        "Android Connected"
                    )
                }

                "saveBlockedNumbers" -> {

                    val numbers =
                        call.argument<List<String>>(
                            "numbers"
                        ) ?: emptyList()

                    BlockedNumberStorage.saveNumbers(
                        this,
                        numbers.toSet()
                    )

                    result.success(
                        "Numbers Saved"
                    )
                }

                else -> {
                    result.notImplemented()
                }
            }
        }
    }
}
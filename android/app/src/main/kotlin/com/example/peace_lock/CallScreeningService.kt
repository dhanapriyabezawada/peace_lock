package com.example.peace_lock

import android.provider.CallLog
import android.telecom.Call
import android.telecom.CallScreeningService
import android.util.Log

class PeaceLockCallScreeningService : CallScreeningService() {

    private fun deleteCallLog(number: String) {

        Log.d(
            "PEACELOCK",
            "deleteCallLog called for $number"
        )

        try {

            val deletedRows =
                contentResolver.delete(
                    CallLog.Calls.CONTENT_URI,
                    "${CallLog.Calls.NUMBER}=?",
                    arrayOf(number)
                )

            Log.d(
                "PEACELOCK",
                "Deleted Rows = $deletedRows"
            )

        } catch (e: Exception) {

            Log.e(
                "PEACELOCK",
                "Delete failed",
                e
            )
        }
    }

    override fun onScreenCall(callDetails: Call.Details) {

        val incomingNumber =
            callDetails.handle?.schemeSpecificPart

        Log.d(
            "PEACELOCK",
            "Incoming Number: $incomingNumber"
        )

        val blockedNumbers =
            BlockedNumberStorage.getNumbers(this)
        Log.d(
            "PEACELOCK",
            "BLOCKED NUMBERS = $blockedNumbers"
        )

        val normalizedIncoming =
            incomingNumber?.takeLast(10)

        if (
            incomingNumber != null &&
            blockedNumbers.any {
                it.takeLast(10) == normalizedIncoming
            }
        ) {

            val response =
                CallResponse.Builder()
                    .setDisallowCall(true)
                    .setRejectCall(true)
                    .setSkipCallLog(true)
                    .setSkipNotification(true)
                    .build()

            respondToCall(
                callDetails,
                response
            )

            Thread {

                try {

                    Thread.sleep(3000)

                    Log.d(
                        "PEACELOCK",
                        "Deleting log for: $incomingNumber"
                    )

                    deleteCallLog(
                        incomingNumber
                    )

                } catch (e: Exception) {

                    Log.e(
                        "PEACELOCK",
                        "Delete Thread Error",
                        e
                    )
                }

            }.start()

        } else {

            respondToCall(
                callDetails,
                CallResponse.Builder()
                    .setDisallowCall(false)
                    .setRejectCall(false)
                    .build()
            )
        }
    }
}
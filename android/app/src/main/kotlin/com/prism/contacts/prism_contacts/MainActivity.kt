package com.prism.contacts.prism_contacts

import android.Manifest
import android.annotation.SuppressLint
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.telecom.PhoneAccountHandle
import android.telecom.TelecomManager
import android.telephony.SmsManager
import android.telephony.SubscriptionManager
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.prism.contacts/telephony"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getSimCards" -> result.success(getSimCards())
                    "sendSms" -> {
                        val phone = call.argument<String>("phone") ?: ""
                        val message = call.argument<String>("message") ?: ""
                        val subscriptionId = call.argument<Int>("subscriptionId")
                        result.success(sendSms(phone, message, subscriptionId))
                    }
                    "makeCall" -> {
                        val phone = call.argument<String>("phone") ?: ""
                        val subscriptionId = call.argument<Int>("subscriptionId")
                        result.success(makeCall(phone, subscriptionId))
                    }
                    else -> result.notImplemented()
                }
            }
    }

    @SuppressLint("MissingPermission")
    private fun getSimCards(): List<Map<String, Any?>> {
        val hasPhoneState = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.READ_PHONE_STATE
        ) == PackageManager.PERMISSION_GRANTED
        if (!hasPhoneState) return emptyList()

        return try {
            val subscriptionManager =
                getSystemService(Context.TELEPHONY_SUBSCRIPTION_SERVICE) as? SubscriptionManager
                    ?: return emptyList()
            val list = subscriptionManager.activeSubscriptionInfoList ?: return emptyList()
            list.map { info ->
                val numberStr = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    try {
                        subscriptionManager.getPhoneNumber(info.subscriptionId)
                    } catch (_: Exception) {
                        ""
                    }
                } else {
                    @Suppress("DEPRECATION")
                    info.number ?: ""
                }
                mapOf(
                    "subscriptionId" to info.subscriptionId,
                    "slotIndex" to info.simSlotIndex,
                    "displayName" to (info.displayName?.toString() ?: ""),
                    "carrierName" to (info.carrierName?.toString() ?: ""),
                    "number" to numberStr
                )
            }
        } catch (_: Exception) {
            emptyList()
        }
    }

    private fun resolveSmsManager(subscriptionId: Int?): SmsManager {
        if (subscriptionId != null) {
            return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                getSystemService(SmsManager::class.java)
                    .createForSubscriptionId(subscriptionId)
            } else {
                @Suppress("DEPRECATION")
                SmsManager.getSmsManagerForSubscriptionId(subscriptionId)
            }
        }
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            getSystemService(SmsManager::class.java)
        } else {
            @Suppress("DEPRECATION")
            SmsManager.getDefault()
        }
    }

    private fun sendSms(
        phone: String,
        message: String,
        subscriptionId: Int?
    ): Map<String, Any?> {
        val hasSendSms = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.SEND_SMS
        ) == PackageManager.PERMISSION_GRANTED
        if (!hasSendSms) {
            return mapOf(
                "sent" to false,
                "error" to "SEND_SMS permission denied"
            )
        }

        val sanitized = phone.replace(Regex("[^0-9+]"), "")
        if (sanitized.isEmpty()) {
            return mapOf(
                "sent" to false,
                "error" to "Invalid phone number"
            )
        }
        if (message.isBlank()) {
            return mapOf(
                "sent" to false,
                "error" to "Message cannot be empty"
            )
        }

        return try {
            val smsManager = resolveSmsManager(subscriptionId)
            val sentIntent = PendingIntent.getBroadcast(
                this,
                0,
                Intent("com.prism.contacts.SMS_SENT"),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            )

            val parts = smsManager.divideMessage(message)
            if (parts.size > 1) {
                val sentIntents = ArrayList<PendingIntent>(parts.size)
                repeat(parts.size) { sentIntents.add(sentIntent) }
                smsManager.sendMultipartTextMessage(sanitized, null, parts, sentIntents, null)
            } else {
                smsManager.sendTextMessage(sanitized, null, message, sentIntent, null)
            }

            mapOf(
                "sent" to true,
                "subscriptionId" to subscriptionId
            )
        } catch (e: Exception) {
            mapOf(
                "sent" to false,
                "error" to (e.message ?: "Failed to send SMS")
            )
        }
    }

    @SuppressLint("MissingPermission")
    private fun findPhoneAccountHandle(subscriptionId: Int): PhoneAccountHandle? {
        return try {
            val hasPhoneState = ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.READ_PHONE_STATE
            ) == PackageManager.PERMISSION_GRANTED
            if (!hasPhoneState) return null

            val telecomManager =
                getSystemService(Context.TELECOM_SERVICE) as? TelecomManager ?: return null
            val handles = telecomManager.callCapablePhoneAccounts
            val subIdStr = subscriptionId.toString()

            val subscriptionManager =
                getSystemService(Context.TELEPHONY_SUBSCRIPTION_SERVICE) as? SubscriptionManager
            val info = try {
                subscriptionManager?.getActiveSubscriptionInfo(subscriptionId)
            } catch (_: Exception) {
                null
            }
            val iccId = info?.iccId ?: ""

            handles.firstOrNull { handle ->
                handle.id == subIdStr ||
                    (iccId.isNotEmpty() && handle.id.contains(iccId)) ||
                    handle.id.contains(subIdStr)
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun makeCall(phone: String, subscriptionId: Int?): Boolean {
        val sanitized = phone.replace(Regex("[^0-9+]"), "")
        if (sanitized.isEmpty()) return false

        val hasCallPhone = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.CALL_PHONE
        ) == PackageManager.PERMISSION_GRANTED
        val action = if (hasCallPhone) Intent.ACTION_CALL else Intent.ACTION_DIAL

        return try {
            val intent = Intent(action, Uri.parse("tel:$sanitized")).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }

            if (subscriptionId != null) {
                val handle = findPhoneAccountHandle(subscriptionId)
                if (handle != null) {
                    intent.putExtra(TelecomManager.EXTRA_PHONE_ACCOUNT_HANDLE, handle)
                }

                val hasPhoneState = ContextCompat.checkSelfPermission(
                    this,
                    Manifest.permission.READ_PHONE_STATE
                ) == PackageManager.PERMISSION_GRANTED
                if (hasPhoneState) {
                    try {
                        val subscriptionManager =
                            getSystemService(Context.TELEPHONY_SUBSCRIPTION_SERVICE) as? SubscriptionManager
                        val slot = subscriptionManager
                            ?.getActiveSubscriptionInfo(subscriptionId)
                            ?.simSlotIndex
                        if (slot != null && slot >= 0) {
                            intent.putExtra("simSlot", slot)
                            intent.putExtra("com.android.phone.extra.slot", slot)
                        }
                    } catch (_: Exception) {
                    }
                }
            }

            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }
}

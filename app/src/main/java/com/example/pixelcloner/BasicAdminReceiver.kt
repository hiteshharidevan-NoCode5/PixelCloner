package com.example.pixelcloner

import android.app.admin.DeviceAdminReceiver
import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.widget.Toast

class BasicAdminReceiver : DeviceAdminReceiver() {
    override fun onProfileProvisioningComplete(context: Context, intent: Intent) {
        enableCrossProfileSharing(context)
        Toast.makeText(context, "Work Profile & file sharing enabled!", Toast.LENGTH_LONG).show()
    }

    companion object {
        fun enableCrossProfileSharing(context: Context) {
            try {
                val dpm = context.getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
                val admin = ComponentName(context, BasicAdminReceiver::class.java)
                if (dpm.isProfileOwnerApp(context.packageName)) {
                    val viewFilter = IntentFilter(Intent.ACTION_VIEW).apply {
                        addCategory(Intent.CATEGORY_DEFAULT)
                        addCategory(Intent.CATEGORY_BROWSABLE)
                        addDataType("*/*")
                    }
                    val sendFilter = IntentFilter(Intent.ACTION_SEND).apply {
                        addCategory(Intent.CATEGORY_DEFAULT)
                        addDataType("*/*")
                    }
                    dpm.addCrossProfileIntentFilter(
                        admin, viewFilter,
                        DevicePolicyManager.FLAG_MANAGED_CAN_ACCESS_PARENT or DevicePolicyManager.FLAG_PARENT_CAN_ACCESS_MANAGED
                    )
                    dpm.addCrossProfileIntentFilter(
                        admin, sendFilter,
                        DevicePolicyManager.FLAG_MANAGED_CAN_ACCESS_PARENT or DevicePolicyManager.FLAG_PARENT_CAN_ACCESS_MANAGED
                    )
                }
            } catch (_: Exception) {}
        }
    }
}

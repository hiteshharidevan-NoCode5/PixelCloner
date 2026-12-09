package com.example.pixelcloner

import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.graphics.Color
import android.net.Uri
import android.os.Bundle
import android.text.Editable
import android.text.TextWatcher
import android.view.View
import android.view.ViewGroup
import android.widget.*
import androidx.appcompat.app.AlertDialog
import androidx.appcompat.app.AppCompatActivity
import androidx.core.content.FileProvider
import org.json.JSONObject
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import kotlin.concurrent.thread

class MainActivity : AppCompatActivity() {

    private lateinit var dpm: DevicePolicyManager
    private lateinit var adminComponent: ComponentName
    private var allApps = listOf<AppItem>()
    private var filteredApps = listOf<AppItem>()
    private lateinit var adapter: ArrayAdapter<AppItem>

    data class AppItem(val label: String, val packageName: String) {
        override fun toString(): String = "$label\n$packageName"
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)

        dpm = getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
        adminComponent = ComponentName(this, BasicAdminReceiver::class.java)

        val tvStatus = findViewById<TextView>(R.id.tvStatus)
        val btnSetupProfile = findViewById<Button>(R.id.btnSetupProfile)
        val btnCheckUpdate = findViewById<Button>(R.id.btnCheckUpdate)
        val etSearch = findViewById<EditText>(R.id.etSearch)
        val lvApps = findViewById<ListView>(R.id.lvApps)

        val isProfileOwner = dpm.isProfileOwnerApp(packageName)

        if (!isProfileOwner) {
            tvStatus.text = "Personal Mode — Tap 'Create Profile' to initialize Work Profile"
            btnSetupProfile.isEnabled = true
            btnSetupProfile.setOnClickListener { startProvisioning() }
        } else {
            BasicAdminReceiver.enableCrossProfileSharing(this)
            tvStatus.text = "Work Profile Active — Tap any app below to clone it"
            btnSetupProfile.isEnabled = false
            btnSetupProfile.alpha = 0.5f
        }

        btnCheckUpdate.setOnClickListener { checkForGitHubUpdate() }

        loadInstalledApps()

        adapter = object : ArrayAdapter<AppItem>(this, android.R.layout.simple_list_item_2, android.R.id.text1, filteredApps) {
            override fun getView(position: Int, convertView: View?, parent: ViewGroup): View {
                val view = super.getView(position, convertView, parent)
                val item = getItem(position)!!
                val text1 = view.findViewById<TextView>(android.R.id.text1)
                val text2 = view.findViewById<TextView>(android.R.id.text2)
                text1.text = item.label
                text1.setTextColor(Color.parseColor("#E6FFFA"))
                text2.text = item.packageName
                text2.setTextColor(Color.parseColor("#81E6D9"))
                return view
            }
        }
        lvApps.adapter = adapter

        etSearch.addTextChangedListener(object : TextWatcher {
            override fun afterTextChanged(s: Editable?) {
                val q = s?.toString()?.lowercase()?.trim() ?: ""
                filteredApps = if (q.isEmpty()) allApps else allApps.filter {
                    it.label.lowercase().contains(q) || it.packageName.lowercase().contains(q)
                }
                adapter.clear()
                adapter.addAll(filteredApps)
                adapter.notifyDataSetChanged()
            }
            override fun beforeTextChanged(s: CharSequence?, start: Int, count: Int, after: Int) {}
            override fun onTextChanged(s: CharSequence?, start: Int, before: Int, count: Int) {}
        })

        lvApps.setOnItemClickListener { _, _, position, _ ->
            val selected = adapter.getItem(position) ?: return@setOnItemClickListener
            if (!isProfileOwner) {
                Toast.makeText(this, "Open the briefcase-badged PixelCloner app in your Work tab first!", Toast.LENGTH_LONG).show()
            } else {
                clonePackage(selected)
            }
        }
    }

    private fun loadInstalledApps() {
        val pm = packageManager
        val packages = pm.getInstalledApplications(PackageManager.MATCH_UNINSTALLED_PACKAGES)
        allApps = packages
            .filter { (it.flags and ApplicationInfo.FLAG_SYSTEM) == 0 || pm.getLaunchIntentForPackage(it.packageName) != null }
            .map { AppItem(pm.getApplicationLabel(it).toString(), it.packageName) }
            .distinctBy { it.packageName }
            .sortedBy { it.label.lowercase() }
        filteredApps = allApps.toMutableList()
    }

    private fun startProvisioning() {
        val intent = Intent(DevicePolicyManager.ACTION_PROVISION_MANAGED_PROFILE).apply {
            putExtra(DevicePolicyManager.EXTRA_PROVISIONING_DEVICE_ADMIN_COMPONENT_NAME, adminComponent)
        }
        if (intent.resolveActivity(packageManager) != null) {
            startActivityForResult(intent, 1001)
        } else {
            Toast.makeText(this, "Managed profiles not supported or one already exists", Toast.LENGTH_LONG).show()
        }
    }

    private fun clonePackage(app: AppItem) {
        try {
            val success = dpm.installExistingPackage(adminComponent, app.packageName)
            if (success) {
                Toast.makeText(this, "Cloned ${app.label} to Work tab!", Toast.LENGTH_SHORT).show()
            } else {
                Toast.makeText(this, "Could not clone ${app.label}", Toast.LENGTH_SHORT).show()
            }
        } catch (e: Exception) {
            Toast.makeText(this, "Error: ${e.message}", Toast.LENGTH_LONG).show()
        }
    }

    private fun checkForGitHubUpdate() {
        Toast.makeText(this, "Checking GitHub for updates...", Toast.LENGTH_SHORT).show()
        thread {
            try {
                val apiUrl = URL("https://api.github.com/repos/hiteshharidevan-NoCode5/PixelCloner/releases/latest")
                val conn = apiUrl.openConnection() as HttpURLConnection
                conn.setRequestProperty("Accept", "application/vnd.github.v3+json")
                val response = conn.inputStream.bufferedReader().readText()
                val json = JSONObject(response)
                val tagName = json.getString("tag_name")
                val assets = json.getJSONArray("assets")
                var apkUrl: String? = null
                for (i in 0 until assets.length()) {
                    val asset = assets.getJSONObject(i)
                    if (asset.getString("name") == "PixelCloner.apk") {
                        apkUrl = asset.getString("browser_download_url")
                        break
                    }
                }
                runOnUiThread {
                    if (apkUrl != null) {
                        AlertDialog.Builder(this)
                            .setTitle("Release $tagName Available")
                            .setMessage("Download and install PixelCloner.apk without uninstalling?")
                            .setPositiveButton("Install Update") { _, _ -> downloadAndInstall(apkUrl) }
                            .setNegativeButton("Cancel", null)
                            .show()
                    } else {
                        Toast.makeText(this, "No PixelCloner.apk found in latest release", Toast.LENGTH_SHORT).show()
                    }
                }
            } catch (e: Exception) {
                runOnUiThread {
                    Toast.makeText(this, "Update check failed: ${e.message}", Toast.LENGTH_LONG).show()
                }
            }
        }
    }

    private fun downloadAndInstall(downloadUrl: String) {
        Toast.makeText(this, "Downloading PixelCloner.apk...", Toast.LENGTH_SHORT).show()
        thread {
            try {
                val file = File(cacheDir, "PixelCloner.apk")
                URL(downloadUrl).openStream().use { input ->
                    file.outputStream().use { output -> input.copyTo(output) }
                }
                val uri: Uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", file)
                val installIntent = Intent(Intent.ACTION_VIEW).apply {
                    setDataAndType(uri, "application/vnd.android.package-archive")
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                runOnUiThread { startActivity(installIntent) }
            } catch (e: Exception) {
                runOnUiThread {
                    Toast.makeText(this, "Download failed: ${e.message}", Toast.LENGTH_LONG).show()
                }
            }
        }
    }
}

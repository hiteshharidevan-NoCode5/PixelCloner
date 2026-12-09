#!/bin/bash
set -e

mkdir -p app/src/main/java/com/example/pixelcloner
mkdir -p app/src/main/res/layout
mkdir -p app/src/main/res/values
mkdir -p app/src/main/res/xml
mkdir -p .github/workflows

# 1. .gitignore (keep raw keystore out of public git commits)
cat << 'INNER' > .gitignore
*.jks
keystore_base64.txt
.gradle/
build/
app/build/
local.properties
INNER

# 2. Root build.gradle
cat << 'INNER' > build.gradle
buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        classpath 'com.android.tools.build:gradle:8.2.2'
        classpath 'org.jetbrains.kotlin:kotlin-gradle-plugin:1.9.22'
    }
}
allprojects {
    repositories {
        google()
        mavenCentral()
    }
}
INNER

# 3. settings.gradle
cat << 'INNER' > settings.gradle
rootProject.name = "PixelCloner"
include ':app'
INNER

# 4. gradle.properties
cat << 'INNER' > gradle.properties
org.gradle.jvmargs=-Xmx2048m -Dfile.encoding=UTF-8
android.useAndroidX=true
kotlin.code.style=official
INNER

# 5. app/build.gradle (configured with release signing and auto-incrementing versionCode)
cat << 'INNER' > app/build.gradle
plugins {
    id 'com.android.application'
    id 'org.jetbrains.kotlin.android'
}

def buildNumber = System.getenv("GITHUB_RUN_NUMBER")?.toInteger() ?: 2

android {
    namespace 'com.example.pixelcloner'
    compileSdk 34

    defaultConfig {
        applicationId "com.example.pixelcloner"
        minSdk 28
        targetSdk 34
        versionCode buildNumber
        versionName "1.${buildNumber}"
    }

    signingConfigs {
        release {
            storeFile file("release-key.jks")
            storePassword "pixelcloner123"
            keyAlias "pixelcloner"
            keyPassword "pixelcloner123"
        }
    }

    buildTypes {
        release {
            signingConfig signingConfigs.release
            minifyEnabled false
        }
    }
    compileOptions {
        sourceCompatibility JavaVersion.VERSION_17
        targetCompatibility JavaVersion.VERSION_17
    }
    kotlinOptions {
        jvmTarget = '17'
    }
}

dependencies {
    implementation 'androidx.core:core-ktx:1.12.0'
    implementation 'androidx.appcompat:appcompat:1.6.1'
    implementation 'com.google.android.material:material:1.11.0'
}
INNER

# 6. AndroidManifest.xml (adds QUERY_ALL_PACKAGES, INTERNET, and FileProvider for in-app updates)
cat << 'INNER' > app/src/main/AndroidManifest.xml
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">

    <uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="android.permission.REQUEST_INSTALL_PACKAGES" />
    <uses-permission android:name="android.permission.QUERY_ALL_PACKAGES" />

    <application
        android:allowBackup="true"
        android:label="PixelCloner"
        android:theme="@style/Theme.MaterialComponents.DayNight.NoActionBar">

        <activity
            android:name=".MainActivity"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>

        <receiver
            android:name=".BasicAdminReceiver"
            android:permission="android.permission.BIND_DEVICE_ADMIN"
            android:exported="true">
            <meta-data
                android:name="android.app.device_admin"
                android:resource="@xml/device_admin_policies" />
            <intent-filter>
                <action android:name="android.app.action.DEVICE_ADMIN_ENABLED" />
                <action android:name="android.app.action.PROFILE_PROVISIONING_COMPLETE" />
            </intent-filter>
        </receiver>

        <provider
            android:name="androidx.core.content.FileProvider"
            android:authorities="${applicationId}.fileprovider"
            android:exported="false"
            android:grantUriPermissions="true">
            <meta-data
                android:name="android.support.FILE_PROVIDER_PATHS"
                android:resource="@xml/file_paths" />
        </provider>

    </application>
</manifest>
INNER

# 7. XML resources
cat << 'INNER' > app/src/main/res/xml/device_admin_policies.xml
<?xml version="1.0" encoding="utf-8"?>
<device-admin>
    <uses-policies />
</device-admin>
INNER

cat << 'INNER' > app/src/main/res/xml/file_paths.xml
<?xml version="1.0" encoding="utf-8"?>
<paths>
    <cache-path name="apk_cache" path="." />
</paths>
INNER

cat << 'INNER' > app/src/main/res/values/strings.xml
<resources>
    <string name="app_name">PixelCloner</string>
</resources>
INNER

# 8. Layout (Teal/Frosted translucent styling + App List + Update button)
cat << 'INNER' > app/src/main/res/layout/activity_main.xml
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:orientation="vertical"
    android:background="#0D1B1E"
    android:padding="20dp">

    <TextView
        android:id="@+id/tvHeader"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:text="PixelCloner"
        android:textColor="#4FD1C5"
        android:textSize="24sp"
        android:textStyle="bold" />

    <TextView
        android:id="@+id/tvStatus"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:layout_marginTop="4dp"
        android:layout_marginBottom="16dp"
        android:textColor="#B2F5EA"
        android:textSize="13sp" />

    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="horizontal"
        android:layout_marginBottom="12dp">

        <Button
            android:id="@+id/btnSetupProfile"
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_weight="1"
            android:layout_marginEnd="6dp"
            android:backgroundTint="#1D4044"
            android:textColor="#E6FFFA"
            android:text="Create Profile" />

        <Button
            android:id="@+id/btnCheckUpdate"
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_weight="1"
            android:layout_marginStart="6dp"
            android:backgroundTint="#234E52"
            android:textColor="#81E6D9"
            android:text="Update App" />
    </LinearLayout>

    <EditText
        android:id="@+id/etSearch"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:hint="Search installed apps..."
        android:textColor="#FFFFFF"
        android:textColorHint="#718096"
        android:backgroundTint="#4FD1C5"
        android:padding="12dp"
        android:layout_marginBottom="8dp" />

    <ListView
        android:id="@+id/lvApps"
        android:layout_width="match_parent"
        android:layout_height="0dp"
        android:layout_weight="1"
        android:divider="#1D4044"
        android:dividerHeight="1dp" />

</LinearLayout>
INNER

# 9. BasicAdminReceiver.kt (enables cross-profile file sharing automatically on setup)
cat << 'INNER' > app/src/main/java/com/example/pixelcloner/BasicAdminReceiver.kt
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
INNER

# 10. MainActivity.kt (App List + Cross-Profile Sharing + GitHub Release Updater)
cat << 'INNER' > app/src/main/java/com/example/pixelcloner/MainActivity.kt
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
INNER

# 11. GitHub Actions Workflow (Builds PixelCloner.apk & PixelCloner.zip and creates a Release)
cat << 'INNER' > .github/workflows/build.yml
name: Build PixelCloner Release

on:
  push:
    branches: [ main ]
  workflow_dispatch:

permissions:
  contents: write

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - name: Checkout code
        uses: actions/checkout@v4

      - name: Set up JDK 17
        uses: actions/setup-java@v4
        with:
          java-version: '17'
          distribution: 'temurin'

      - name: Setup Gradle
        uses: gradle/actions/setup-gradle@v3
        with:
          gradle-version: '8.5'

      - name: Decode Keystore
        run: echo "${{ secrets.KEYSTORE_BASE64 }}" | base64 --decode > app/release-key.jks

      - name: Build Signed Release APK
        run: gradle assembleRelease

      - name: Package Identically Named APK & ZIP
        run: |
          mkdir -p release_out
          cp app/build/outputs/apk/release/app-release.apk release_out/PixelCloner.apk
          cd release_out && zip PixelCloner.zip PixelCloner.apk

      - name: Publish GitHub Release
        uses: softprops/action-gh-release@v2
        with:
          tag_name: v1.${{ github.run_number }}
          name: PixelCloner v1.${{ github.run_number }}
          files: |
            release_out/PixelCloner.apk
            release_out/PixelCloner.zip
        env:
          GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
INNER

echo "All files generated successfully!"

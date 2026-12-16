import re
p = "android/app/src/main/AndroidManifest.xml"
s = open(p, encoding="utf8").read()
extra = """
        <provider
            android:name="sk.fourq.otaupdate.OtaUpdateFileProvider"
            android:authorities="${applicationId}.ota_update_provider"
            android:exported="false"
            android:grantUriPermissions="true">
            <meta-data
                android:name="android.support.FILE_PROVIDER_PATHS"
                android:resource="@xml/filepaths" />
        </provider>
        <receiver android:name="sk.fourq.otaupdate.InstallResultReceiver" android:exported="false">
            <intent-filter>
                <action android:name="${applicationId}.ACTION_INSTALL_COMPLETE"/>
            </intent-filter>
        </receiver>
    """
assert "</application>" in s
s = s.replace("</application>", extra + "</application>", 1)
perms = """
    <uses-permission android:name="android.permission.INTERNET"/>
    <uses-permission android:name="android.permission.REQUEST_INSTALL_PACKAGES"/>"""
s, n = re.subn(r"(<manifest[^>]*>)", lambda m: m.group(1) + perms, s, count=1)
assert n == 1
open(p, "w", encoding="utf8").write(s)
print("manifest ok")

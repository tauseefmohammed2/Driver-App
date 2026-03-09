# Google Maps not showing – debug steps

Your app **does** read the API key (you saw `MapsApiKey: API key found`). If the map is still blank, use this to find the cause.

---

## 1. Test with an unrestricted key (fastest check)

In **Google Cloud Console** → **APIs & Services** → **Credentials**:

1. Click **+ CREATE CREDENTIALS** → **API key**.
2. Copy the new key. Do **not** add any restrictions.
3. In this project, open `android/app/src/main/AndroidManifest.xml`.
4. Replace the value of `com.google.android.geo.API_KEY` with this new key.
5. **Uninstall the app** from the device/emulator (so the old key isn’t cached).
6. Run: `flutter clean && flutter run`.
7. Open the Map tab.

- **If the map loads** → The problem is with your **original key’s restrictions** (SHA-1 or package name). Fix the original key or keep using the new one and add restrictions later.
- **If the map is still blank** → The issue is likely **Maps SDK for Android** not enabled or **billing** in the same project. Enable the API and billing, then try again.

---

## 2. If you use key restrictions, verify them

For the key that you use in the app:

**Application restrictions**

- If set to **Android apps**:
  - **Package name** must be exactly: `com.example.tracking_app`
  - **SHA-1**: use the **debug** fingerprint for `flutter run`:
    - Run: `cd android && ./gradlew signingReport`
    - Under `Variant: debug`, copy the **SHA1** line (long hex string). In the Console, add it without colons (e.g. `AB:CD:EF` → `ABCDEF`) or with colons depending on what the Console accepts.

**API restrictions**

- Either set to **Don’t restrict key**,  
- Or set **Restrict key** and add **Maps SDK for Android** to the list. If this API is missing, tile requests are blocked and the map stays blank.

---

## 3. Same project for key, API, and billing

- The API key is tied to **one** Google Cloud project.
- In that **same** project:
  - **APIs & Services** → **Library** → enable **Maps SDK for Android**.
  - **Billing** → ensure a billing account is linked (required for Maps).

---

## 4. See what the Maps SDK reports (optional)

With the app running and the Map tab open:

```bash
adb logcat | grep -iE "google|maps|auth|authorization|api|key"
```

Look for lines mentioning authorization failure or invalid key; they usually point to restriction or API/billing issues.

# Google Maps setup (fix blank map)

If the pickup-address screen shows a blank/beige area with only the Google logo and no map tiles, the Maps SDK is not correctly enabled or the API key is restricted.

## 1. Open Google Cloud Console

Go to [Google Cloud Console](https://console.cloud.google.com/) and select the project that owns your API key (the one in `android/app/src/main/AndroidManifest.xml` and `ios/Runner/AppDelegate.swift`).

## 2. Enable the Maps SDKs

- Go to **APIs & Services** → **Library**.
- Search for **Maps SDK for Android** → open it → click **Enable**.
- Search for **Maps SDK for iOS** → open it → click **Enable**.

## 3. Enable billing

Google Maps Platform requires billing to be enabled on the project (you get a monthly free credit; map usage in development usually stays within it).

- Go to **Billing** in the left menu and link a billing account to this project.
- If you don’t have one, create a billing account (credit card required; free tier is applied automatically).

## 4. Check API key restrictions (if any)

- Go to **APIs & Services** → **Credentials**.
- Open your API key.

If **Application restrictions** are set:

- **Android**: Add your app’s package name (e.g. `com.example.tracking_app`; check `android/app/build.gradle` for `applicationId`). If you use “Android apps”, add the package name and your signing SHA-1 (from `keytool -list -v -keystore ~/.android/debug.keystore` for debug).
- **iOS**: Add your app’s bundle ID (e.g. `com.example.trackingApp`; check Xcode or `ios/Runner/Info.plist`).

If the key is **unrestricted**, it will work from any app; use restrictions in production for security.

## 5. Wait and rebuild

After enabling the APIs and billing, wait a few minutes, then:

- Fully close the app and run again: `flutter run`
- Or do a clean run: `flutter clean && flutter run`

Once the key is valid and the correct Maps SDKs are enabled, the map tiles should load on the pickup address screen.

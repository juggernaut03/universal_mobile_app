# avantilowprice flavor

This flavor's `applicationId` is `com.avantilowprice.androidapp`. The
`google-services.json` checked in here is the REAL config for the
`avanti-low-price` Firebase project (replaced the initial dev placeholder
2026-11-29, same day as onboarding) — push notifications work once the
corresponding service-account JSON is set on this tenant's
`secrets.firebase_service_account_json` in `Universal_Control.projects` (see
`utils/fcm.js`).

Optional: drop `mipmap-*/launcher_icon.png` overrides in
`android/app/src/avantilowprice/res/` for a tenant-specific app icon;
otherwise the shared icon in `src/main/res` is used.

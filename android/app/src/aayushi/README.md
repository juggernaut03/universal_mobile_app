# aayushi flavor

This flavor's `applicationId` is `com.aayushi.androidapp`. The
`google-services.json` checked in here is the REAL config for the
`aayushi-super-shoppy` Firebase project, provided by the client along with
their own release keystore (`android/aayushi.jks` / `key.aayushi.properties`,
both gitignored) — push notifications work once the corresponding
service-account JSON (`aayushi-super-shoppy-e6fbc77b2803.json`, provided
alongside the Firebase config) is set on this tenant's
`secrets.firebase_service_account_json` in `Universal_Control.projects` (see
`utils/fcm.js`).

iOS bundle ID `com.aayushi.iosapp` was provided in the client's
`GoogleService-Info.plist`, but no iOS flavor exists for any tenant yet — not
wired up.

`Project.status` for RET4782 is `inactive` in `Universal_Control` — this
tenant isn't live yet.

Optional: drop `mipmap-*/launcher_icon.png` overrides in
`android/app/src/aayushi/res/` for a tenant-specific app icon; otherwise the
shared icon in `src/main/res` is used.

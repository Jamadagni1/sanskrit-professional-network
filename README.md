# Sanskrit Professional Network

Flutter-based Sanskrit professional community app with Supabase authentication, profiles, posts, connections, messaging, jobs, events, support tickets and Sanskrit AI.

## Build

```bash
flutter pub get
flutter build apk --release --dart-define=SUPABASE_PUBLISHABLE_KEY="$SUPABASE_PUBLISHABLE_KEY"
```

GitHub Actions expects the repository secret `SUPABASE_PUBLISHABLE_KEY`. Use only the Supabase public publishable key (or legacy anon JWT), never a service-role/secret key.

## Backend setup

See `SUPABASE_SETUP.md` for Supabase configuration, admin/co-admin migration, and secure Sanskrit AI Edge Function deployment. Do not run the historical `supabase/schema_v16.sql` against an already-running production database.

## Version

User-facing app version: 1.0. Build metadata: 1.0.0+21.


## V34.1.3 Profile Editor migration
Run `supabase/migrations/202612300003_profile_portfolio_fields.sql` in the Supabase SQL Editor before testing the new Certificates, Video Portfolio, Research Interests and Achievements fields. Existing profile fields and avatar/cover storage are retained.


## V34.1.3 Profile Editor migration
Run `supabase/migrations/202612300003_profile_portfolio_fields.sql` in Supabase SQL Editor before testing profile languages, Certificates, Video Portfolio, Research Interests and Achievements. Existing DP/avatar and cover photo fields and storage flow are retained.


## V34.1.5 – Profile and Localization Bug Fixes
- Removed the redundant Professional Details card from My Profile; portfolio editing remains in the full-screen editor.
- Restored own published posts using the same `media_urls` field as the feed.
- Filtered editor placeholder/demo text from profile identity fields and fixed placeholder whitespace matching.
- Added Hindi/English translations for the Connections and profile editor labels.
- Shortened the My Profile app-bar title.
- Kept profile editor open when the core profile save fails, instead of silently closing.
- Flutter compilation has not been run in this environment; verify with GitHub Actions.

## V34.1.6.3
See `V34.1.6.3_CHANGELOG.md` for profile post interactions, connection cancellation, backend-only data-source selection and verification limitations.


## V34.1.6.4
Profile display cleanup: hide placeholder institution/about text and empty portfolio lists, use the bundled app logo on About the Platform, and increment Android version code to 23. This package is not yet a signed Play Store AAB.

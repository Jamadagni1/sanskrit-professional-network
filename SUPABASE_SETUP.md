# Sanskrit Professional Network — V16 Supabase Setup Pack

## Files
- `Sanskrit_Network_V16_main.dart` — V15 UI retained; Supabase Auth integration is prepared but remains disabled until credentials are added.
- `pubspec_V16.yaml` — adds `supabase_flutter`.
- `supabase_v16/schema_v16.sql` — tables, profile creation trigger, baseline Row Level Security policies, and storage buckets/policies.

## Current safe state
- Demo Mode remains ON (`AppConfig.useDemoData = true`).
- Supabase project URL and publishable key are placeholders in `SupabaseConfig`.
- No Supabase project is connected and no user data is uploaded.
- Do not place a Supabase `service_role` or secret key in Flutter code or GitHub.

## Final connection sequence (do this only when ready)
1. Create a Supabase project and copy its Project URL and publishable key from the Dashboard Connect panel.
2. Open SQL Editor and run `supabase_v16/schema_v16.sql`.
3. Replace `YOUR_SUPABASE_PROJECT_URL` and `YOUR_SUPABASE_PUBLISHABLE_KEY` in `SupabaseConfig` with those two values.
4. In Authentication settings, configure email confirmation and password reset redirect settings for the app.
5. Run `flutter pub get`, then build and test signup, email confirmation, login, password reset, logout, and RLS access.
6. Keep Demo Mode enabled until feature repositories have been migrated and tested against the new tables. Do not switch `useDemoData` off merely because Auth connects.

## Important scope note
V16 prepares Supabase Auth, schema, storage, and security policies. Existing feed/jobs/connections/chat screens still use the V15 in-memory demo repositories. Persistent feature data migration is a separate next implementation step and must be completed before enabling Backend Mode.

# Buyora

### Developed by Team Still Loading

Buyora is a Flutter e-commerce application for customers and store administrators. It uses Supabase for authentication, PostgreSQL data, row-level security, realtime updates, and product image storage.

## Main features

- Browse products and categories without signing in
- Search, product details, favorites, and customer ratings and comments
- Email/password and Google sign-in through Supabase Auth
- Customer profiles, saved addresses, inbox, and order history
- Admin tools for products, categories, customers, orders, and inventory
- Cart, direct purchase, coupons, and checkout
- Dark and light themes with Buyora motion and brand styling
- Arabic and English interface with a saved language switch and RTL layout for Arabic

## Technology

- Flutter and Dart
- Supabase Auth, PostgreSQL, RLS, Realtime, and Storage
- Android Studio for Android development

## Packages used

- `supabase_flutter`: Supabase authentication, user sessions, realtime updates, and Storage.
- `dio`: typed REST requests to Supabase PostgREST for catalog, category, and public review reads.
- `provider`: app-wide authentication/session, catalog cache, theme, and language state.
- `go_router`: named navigation, route parameters, and role-aware redirects.
- `shared_preferences`: theme, language, onboarding, and recently viewed settings saved on device.
- `cached_network_image`: product image loading and caching.
- `image_picker`: selecting product images in admin tools.
- `fl_chart`: admin analytics charts.
- `google_fonts`: Manrope typography.

## Architecture and state flow

The app is organized by feature under `lib/features`, with shared models, themes, routing, providers, and services in their own folders. Widgets do not build HTTP requests. Catalog screens read through `CatalogProvider`, which reuses in-flight and completed product/category requests and invalidates a failed request when the user retries. `ProductRepository` maps backend rows into app models, while `SupabaseRestApi` owns Dio configuration, request headers, timeouts, and network error mapping.

Catalog flow: screen → `CatalogProvider` → `ProductRepository` → `SupabaseRestApi` (Dio) → Supabase REST API. `FutureBuilder` renders loading, data, empty, and error states; the error state explains common connection/permission failures and offers retry. The Supabase publishable key is sent in the `apikey` header, and a signed-in user's access token is sent separately as a bearer token so database RLS can enforce that user's permissions. The key is public by design; never place a Supabase secret/service-role key in the app.

`Provider`/`ChangeNotifier` carries state shared across screens: `AuthProvider` and `AuthSessionProvider` control sign-in and role-aware routing; `CatalogProvider` shares catalog requests; `ThemeProvider` and `LanguageProvider` persist user preferences. `StatefulWidget` state remains local for temporary form input, filters, and screen-only interactions. Supabase Flutter remains responsible for Auth, Realtime subscriptions, Storage, and secure writes; Dio handles catalog REST reads.

Catalog layouts constrain wide screens and calculate product columns and card proportions from the available width. Category tiles use a maximum item width, while scrollable content remains usable on narrow phones.

## Requirements

- Flutter stable with Dart 3.6 or later
- Android Studio and an Android emulator or device
- A Supabase project

## Supabase setup

1. Create a Supabase project at [supabase.com](https://supabase.com/) if needed.
2. For a **new, empty project only**, open **SQL Editor** and run the files in `supabase/migrations` in filename order. The existing Buyora project already has its schema and catalog data; do not rerun its initial schema migration.
3. In **Project Settings → API**, copy the Project URL and publishable key. The publishable key is intended for client apps. Never put the `service_role` key in Flutter.
4. Email/password sign-in is enabled in Supabase Auth. To allow direct sign-in for local demos, disable email confirmation in **Authentication → Providers → Email**.
5. To run the app, provide the project URL and publishable key:

```powershell
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```

Guests can browse the catalog before signing in. Cart, checkout, favorites, orders, and admin tools require an account.

### Google sign-in

The Flutter app uses Supabase's browser OAuth flow. In Google Cloud Console, create an OAuth client with application type **Web application**. In Supabase **Authentication → Providers → Google**, enable Google and enter the client ID and secret. Copy the callback URL shown by Supabase into the OAuth client's **Authorized redirect URIs**. In **Authentication → URL Configuration → Additional Redirect URLs**, add `com.buyora.buyora://login-callback` for Android/iOS and the local or deployed web URL for web. Restart the app after saving. Never include the Google client secret in Flutter source code.

## Admin access

New accounts receive the `customer` role. To promote a trusted account, register it first and make sure its profile exists. Then run this in Supabase SQL Editor, replacing the sample email with the account's email:

```sql
update public.profiles
set role = 'admin'
where lower(email) = lower('YOUR_VALID_EMAIL');
```

The configured admin account is:

- Email: `anaselkholy66@gmail.com`

Never assign roles from the client. Product images use the `product-images` bucket. Checkout and stock changes use database functions and RLS policies.

## Import the initial catalog

Run the importer from the project root. Keep the Supabase secret key in the local PowerShell session only; it bypasses RLS and must not be added to Flutter, source control, or screenshots.

```powershell
$env:SUPABASE_URL = "https://YOUR_PROJECT.supabase.co"
$env:SUPABASE_SECRET_KEY = "YOUR_SECRET_KEY"
python tools/import_dummyjson.py
```

The importer uses Python's standard library and upserts products by their stable DummyJSON source ID.

## Project phases

| Phase | Focus | Main work |
| --- | --- | --- |
| 1 | Setup and architecture | Flutter project structure, routing, shared services, and Supabase connection |
| 2 | UI and theme | Buyora colors, typography, dark/light themes, motion, and reusable components |
| 3 | Authentication and roles | Sign-up, sign-in, Google OAuth, customer access, and admin roles |
| 4 | Customer screens | Home, categories, search, product details, favorites, profile, and reviews |
| 5 | Admin dashboard | Product and category management, customers, orders, and inventory |
| 6 | Supabase and catalog import | Database schema, RLS policies, Storage setup, and initial product data |
| 7 | Cart and checkout | Cart updates, direct purchase, coupons, address details, and checkout |
| 8 | Orders and analytics | Order status and history, customer inbox, dashboard metrics, and summaries |
| 9 | Testing and final polish | Run through key flows, fix issues, refine responsive layouts, and prepare release builds |


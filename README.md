# Global B2B Trading

**Tagline:** Connect. Negotiate. Trade.

Website: https://balelali.github.io/global-b2b-trading/

Global B2B Trading is an early-stage international B2B marketplace. The public site is hosted on GitHub Pages and uses Supabase Auth, database tables and Row Level Security (RLS).

## Key files

- `index.html` — public homepage, seller membership explanation and account forms.
- `about.html` — public description of marketplace features, membership and current limitations.
- `contact.html`, `privacy.html` and `terms.html` — public support and policy information.
- `dashboard.html` — buyer, seller and administrator dashboards.
- `manifest.webmanifest` and `service-worker.js` — installable-app metadata and a network-only navigation fallback; authenticated content is not cached offline.
- `assets/` — dashboard scenic background styles and script.
- `supabase/` — database setup and security migrations.

## Current implemented features

- Public homepage with buyer/seller email registration, sign-in, Google sign-in, email confirmation, password reset and resend-confirmation controls. After `complete-google-profile.sql` and `require-complete-google-registration.sql` are applied, Google registration requires complete buyer/seller details before a marketplace profile is created.
- Buyer dashboard: browse the active supplier product feed, send quotation requests (RFQs), exchange private RFQ messages with the relevant supplier, publish buyer requirements, review seller bids and use private bid conversations. Buyer accounts see supplier listings; they do not receive the seller-facing buyer-requirement feed.
- Seller dashboard: publish and manage product listings, review product RFQs, exchange private RFQ messages with the relevant buyer, browse the privacy-safe open buyer-requirement feed, submit bids and privately message the buyer. Seller accounts do not receive the buyer-facing supplier-product feed.
- Seller bidding and private bid messaging require an active, administrator-approved membership.
- Seller membership plans: **$9 monthly** or **$99 yearly**.
- Admin dashboard: review membership payments, manage buyer requirements, sellers, users and products, review RFQs, export RFQ reports and view private buyer/seller contact details. Admin Message Monitoring can review private RFQ and requirement-bid conversation participants and histories after its SQL migration is applied.
- Profile photo upload for signed-in marketplace users (JPG, PNG or WebP; maximum 2 MB). Uploaded photos are stored in a private bucket and displayed to their owner with short-lived signed URLs.

## Payment status — important

**Membership payment submission is currently disabled.** The seller dashboard does not accept Nagad transaction references or any other local/manual payment while an official USD checkout is unavailable. Do not send money to the platform for membership at this time.

Registration and browsing remain free. The displayed membership reference prices are **$9 monthly** and **$99 yearly**, but sellers cannot currently purchase or activate a new paid membership through the website. Bidding and private buyer contact remain restricted to sellers whose membership is already active and administrator-approved.

No PayPal checkout, payment link, automatic USD collection or payment reconciliation is connected. Do not advertise any payment method as available until a real provider has been integrated and successfully tested.

## Required Google OAuth provider configuration

The homepage's **Continue with Google** button uses Supabase Auth OAuth and redirects users to the project dashboard. The SQL migrations alone do not enable Google sign-in. Configure both Google Cloud and Supabase before advertising this option:

1. In Google Cloud, create an OAuth client with application type **Web application**.
   - Authorized JavaScript origin: `https://balelali.github.io` (origin only; do not add the repository path).
   - Authorized redirect URI: `https://koxsrvmzzpnzfgrufcto.supabase.co/auth/v1/callback`.
2. In Supabase **Authentication → Providers → Google**, enable Google and enter that OAuth client ID and client secret. Keep the client secret in Supabase only; never put it in HTML, JavaScript or GitHub.
3. In Supabase **Authentication → URL Configuration**, set:
   - Site URL: `https://balelali.github.io/global-b2b-trading/`
   - Additional Redirect URLs: `https://balelali.github.io/global-b2b-trading/` and `https://balelali.github.io/global-b2b-trading/dashboard.html`
4. Apply `supabase/complete-google-profile.sql` and then `supabase/require-complete-google-registration.sql` in the migration order below. The second migration updates the Auth profile trigger so a Google identity cannot enter the marketplace until the buyer/seller profile is completed.
5. Test both a new Google account and an existing account. For a new account, complete Account type, Full name, Company name and Country on the homepage before selecting Google sign-in. Confirm that the user returns to the dashboard with the correct marketplace role.

The Google callback URI belongs in Google's **Authorized redirect URIs**; the website URLs belong in Supabase's **Site URL / Redirect URLs**. See the [Supabase redirect URL documentation](https://supabase.com/docs/guides/auth/redirect-urls).

## Database setup and migration order

Open the Supabase project SQL Editor and apply only the migrations that are still missing from that project. Do not assume that a file in GitHub has already been executed in Supabase.

### Base setup

1. `supabase/schema.sql` — initial profiles table and Auth profile-creation trigger. Run once on a new database.
2. `supabase/dashboard.sql` — products, RFQs, buyer requirements, bids, private bid messages and seller memberships. Run after the base schema.

### Marketplace/admin/security migrations

After the base setup, apply these migrations in order if they are still missing from the Supabase project. The sequence matters: several newer admin migrations depend on the trusted-admin helper, and the final policy migration must be applied after earlier policy changes.

**Legacy admin and privacy policies — apply these first:**

1. `supabase/enable-admin-role.sql` — allows the `admin` profile role and assigns it to the configured administrator Auth account. The administrator account must already exist and have a profile.
2. `supabase/admin-users.sql` — account status and admin user-management functions.
3. `supabase/complete-google-profile.sql` — securely saves the selected Google signup role and initial business details before the account starts marketplace activity.
4. `supabase/require-complete-google-registration.sql` — prevents Google OAuth from creating an active marketplace profile until Account type, Full name, Company name and Country are completed; preserves existing complete accounts.
5. `supabase/admin-contact-directory.sql` — initial admin-only buyer/seller email and phone directory.
6. `supabase/admin-products.sql` — initial admin product review and status control.
7. `supabase/admin-requirements.sql` — initial admin requirement management.
8. `supabase/admin-rfqs.sql` — initial admin RFQ visibility policy.
9. `supabase/protect-buyer-privacy.sql` — removes buyer IDs from ordinary authenticated RFQ/requirement column access and provides admin-only reporting.
10. `supabase/admin_rfq_export.sql` — admin RFQ report/export function and profile-directory policy. Apply after the privacy migration.

**Trusted-admin hardening and dependent admin features — apply after the legacy files above:**

11. `supabase/admin-role-hardening.sql` — creates `is_trusted_marketplace_admin()` and replaces legacy email-only admin policies/RPCs. Admin access now requires both the configured administrator email and `profiles.role = 'admin'`. Apply this before the dependent files.
12. `supabase/admin-membership-review.sql` — admin-only seller membership history RPC; requires the helper from step 11.
13. `supabase/admin-sellers.sql` — admin-only seller profile visibility; requires the helper from step 11.
14. `supabase/admin-membership-payment-hardening.sql` — hardens membership payment visibility and approval/history RPCs; requires the helper from step 11.
15. `supabase/admin-requirements-rpc-hardening.sql` — adds the role-checked admin requirement-list RPC used by the dashboard.
16. `supabase/verification-audit-and-security.sql` — current verification migration, including the admin-only verification audit RPC used by the dashboard. Use this current file instead of relying only on the older `verification-badges.sql`. If the older file was already applied, run this newer migration afterward.
17. `supabase/admin-message-monitoring.sql` — admin-only, read-only RPCs for conversation lists and private RFQ/bid chat histories.

**Final marketplace policy and supporting migrations:**

18. `supabase/enforce-account-suspension.sql` — applies active/suspended account checks and replaces legacy permissive product, RFQ and message policies. Run after `admin-users.sql`, `dashboard.sql`, buyer-privacy and the admin policy migrations above. Re-run it after any later migration that recreates the affected product, RFQ or RFQ-message policies.
19. `supabase/fix-buyer-requirement-feed-permissions.sql` — creates the seller/admin authorization helper and limits authenticated buyer-requirement reads to the commercial columns needed for the open feed. Run after `protect-buyer-privacy.sql` and `enforce-account-suspension.sql`.
20. `supabase/create-seller-buyer-requirement-feed-view.sql` — creates the `seller_buyer_requirement_feed` view used by the Seller Portal Buyer Feed. It exposes open requirement details but not `buyer_id` or buyer contact fields. Run immediately after step 19.
21. `supabase/prevent-duplicate-membership-requests.sql` — adds a database trigger to prevent duplicate pending membership requests and overlapping active memberships. Run after `dashboard.sql` and `enforce-account-suspension.sql`.
22. `supabase/profile-photos.sql` — private profile photo storage bucket, owner-only object policies and avatar RPC. If this migration was previously run while the bucket was public, re-run the updated file to make the bucket private.
23. `supabase/lock-marketplace-identities.sql` — prevents RFQ/bid ownership and original request identity fields from being rewritten.
24. `supabase/update-seller-membership-pricing.sql` — updates the seller payment-submission policy to accept the current $9 monthly / $99 yearly prices. Run after `dashboard.sql` and any later migration that recreates the seller membership insert policy.
25. `supabase/product-images-and-bid-counts.sql` — adds public product-listing image storage with seller-only uploads, the `products.image_paths` field, and count-only RPCs for product RFQs and buyer-requirement bids. Run after `enforce-account-suspension.sql`, `create-seller-buyer-requirement-feed-view.sql`, and the other current privacy/security migrations.

The migrations above are source files only until they are run in the correct Supabase project. Do not assume that a file in GitHub has already been executed in Supabase.
**Important re-run warning:** Do not re-run `schema.sql` on an existing database. Although `dashboard.sql` uses `IF NOT EXISTS`, it recreates baseline policies and grants. If you must re-run `dashboard.sql` on an existing project, do not stop after `enforce-account-suspension.sql`: re-apply `protect-buyer-privacy.sql`, the dependent admin-hardening migrations in the order above, `enforce-account-suspension.sql`, and then the two seller-feed migrations in steps 19–20. This restores the column-level buyer privacy grants as well as the current policies. Do not leave `dashboard.sql` as the last policy/grant migration.

**Important admin-hardening order:** The legacy files `admin-users.sql`, `admin-contact-directory.sql`, `admin-products.sql`, `admin-requirements.sql`, `admin-rfqs.sql` and `admin_rfq_export.sql` install initial admin policies/RPCs. Run `admin-role-hardening.sql` after those files. If any of those legacy files is run again later, re-run `admin-role-hardening.sql` afterward; then re-run the helper-dependent files `admin-membership-review.sql`, `admin-sellers.sql` and `admin-membership-payment-hardening.sql` as needed. Do not run helper-dependent files before `admin-role-hardening.sql`.

**Important policy ordering rule:** `enforce-account-suspension.sql` is the final policy-hardening step for products, RFQs and RFQ messages. The seller requirement-feed permission migration and its view must then be applied in steps 19–20. Do not run an older policy-creation or grant script after these privacy migrations without restoring the documented sequence. GitHub commits do not execute SQL in Supabase; each required migration must still be applied in the SQL Editor. Apply only missing migrations in order; do not run every file blindly or run a data-repair script unless the specific issue exists.

**RFQ role-check update:** On an existing Supabase project, re-run the current `enforce-account-suspension.sql` from this repository to apply the buyer-role checks for RFQ creation and private RFQ conversations. This migration is safe to re-run and does not change existing marketplace records. Do not re-run `dashboard.sql` on an existing database.

**Profile-photo privacy update:** Re-run the current `profile-photos.sql` on an existing project to change the `profile-photos` bucket from public to private. The dashboard uses a short-lived signed URL to display the signed-in user's own uploaded photo. This migration is safe to re-run.

### Optional repair scripts

- `supabase/fix-buyer-requirement-bids-permission.sql` — older targeted repair for buyer-owned bid reads and private bid messages when the restricted `buyer_id` column caused permission errors. The current `enforce-account-suspension.sql` includes these helper policies, so re-run that current enforcement file instead of applying this repair separately.
- `supabase/fix-membership-approval.sql` — use only if the administrator membership approval function needs repair.
- `supabase/fix-rfq-reply-status.sql` — a targeted data update for RFQs whose status is still `new` despite having a seller reply. It changes existing rows; do not run unless that inconsistency is present.
- `supabase/require-active-membership-for-bid-messages.sql` — a targeted policy repair for older deployments where the bid-message read/send policies do not yet require an active seller membership. The current `supabase/enforce-account-suspension.sql` already installs the same checks, so this separate repair is not needed when the current enforcement migration has been applied successfully.
- `supabase/fix-rfq-conversation-permission.sql` — targeted repair for the RFQ private-chat `permission denied for table rfqs` error caused by the buyer-privacy column grants. It replaces the RFQ-message policies with a restricted boolean helper and does not restore table-level SELECT or expose buyer IDs.

## Privacy and security model

- Buyer identity fields are intended to remain hidden from seller-facing requirement/RFQ queries. The seller requirement-feed view exposes commercial requirement fields only and omits `buyer_id`; the admin has separate privileged reporting functions.
- Requirement bids and their private messages are scoped to the requirement owner and the bidding seller. Buyer-side RFQ creation and RFQ chat require a buyer profile; seller-side RFQ chat requires the relevant seller profile and an active membership.
- RFQs are scoped to the buyer and the seller who owns the relevant product.
- Seller payment references are visible to the seller who submitted them and the administrator, not to public directories.
- Seller bidding and seller-side private bid messages are also gated by active membership in the database policies.
- The configured administrator email is checked by the admin SQL functions. Keep that identity secure.
- The browser must contain only the Supabase publishable key. Never put a Supabase secret/service-role key or database password in website code.

These rules have been reviewed in the repository source. They still require live, separate-account testing in Supabase before the site can be described as security-tested.

## Known launch limitations

- The public About, Contact, Terms and Privacy pages are published and linked from the homepage footer and sitemap. The Contact page publishes `balelali953@gmail.com` as the administrator support email; the operator must keep this mailbox monitored and reachable.
- The Privacy and Terms pages are general disclosures, not jurisdiction-specific legal advice. The legal operator name and applicable jurisdiction are not identified on the pages. The operator must confirm those details and arrange appropriate review before relying on them for a commercial launch.
- A fixed data-retention/deletion process and a definite membership cancellation/refund policy are not yet published. Sellers should obtain written confirmation of membership duration, cancellation and refund terms before sending a Nagad payment.
- PayPal is not available in the current seller payment form; there is no connected PayPal checkout.
- There is no automatic payment reconciliation, escrow, order-management or shipping integration.
- Manual Admin-assigned Verified badges are implemented, but they reflect the platform administrator’s own review only. Independent third-party or government identity verification and certification are not provided.
- Product RFQs now have a private two-way message interface for the buyer and the relevant supplier. The admin RFQ report does not display private RFQ chat content.
- The marketplace has not yet passed end-to-end tests with separate buyer, seller and administrator accounts.
- A successful GitHub Pages deployment workflow confirms the static publishing job only; it does not replace browser, mobile-device or live Supabase/RLS testing.

Do not describe the marketplace as verified, escrow-protected, payment-integrated or production-ready until the relevant features and live tests are complete.

## Free hosting and service limits

- GitHub Pages hosts the static frontend, subject to GitHub Pages limits and terms.
- Supabase Auth and database usage are subject to the active Supabase plan and its current limits.
- This is an early-stage marketplace, not a legal, payment, logistics or identity-verification service.

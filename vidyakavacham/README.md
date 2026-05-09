Vidyakavacham - Production Setup

1. Create a Supabase project.
2. Run:
- `sql/schema.sql`
- `sql/auth_and_storage_setup.sql`
3. Update `/js/supabase.js` with:
- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
4. Supabase Auth settings:
- Auth > URL Configuration > Site URL:
  - `http://localhost:5500` (dev)
  - your production domain (prod)
- Redirect URLs:
  - `http://localhost:5500/dashboard.html`
  - `https://your-domain.com/dashboard.html`
5. Google OAuth setup:
- In Google Cloud Console:
  - Create OAuth Client (Web application)
  - Authorized JavaScript origins:
    - `https://YOUR_PROJECT_REF.supabase.co`
  - Authorized redirect URI:
    - `https://YOUR_PROJECT_REF.supabase.co/auth/v1/callback`
- Copy Google Client ID and Secret to:
  - Supabase Dashboard > Authentication > Providers > Google
  - Enable provider
6. Start app:
- `python -m http.server 5500`
- Open `http://localhost:5500/index.html`

Google Sign-In button code (already wired in project):

```javascript
const { error } = await sb.auth.signInWithOAuth({
  provider: "google",
  options: {
    redirectTo: `${window.location.origin}/dashboard.html`,
    queryParams: { access_type: "offline", prompt: "consent" }
  }
});
if (error) auth.toast(error.message);
```

Security highlights:
- RLS on application tables.
- Storage bucket RLS policies.
- File type + max-size validation.
- Role-based admin access (`users.role = 'admin'`).

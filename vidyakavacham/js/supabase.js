// Production-ready Supabase client configuration
// 1) Replace values below
// 2) Ensure Site URL and Redirect URLs in Supabase Auth include your domain(s)
const SUPABASE_URL = "https://YOUR_PROJECT_REF.supabase.co";
const SUPABASE_ANON_KEY = "YOUR_SUPABASE_ANON_PUBLIC_KEY";

const sb = window.supabase.createClient(SUPABASE_URL, SUPABASE_ANON_KEY, {
  auth: {
    persistSession: true,
    autoRefreshToken: true,
    detectSessionInUrl: true,
    flowType: "pkce"
  },
  global: {
    headers: {
      "x-client-info": "vidyakavacham-web"
    }
  }
});

window.sb = sb;

// Keep client session state in sync
sb.auth.onAuthStateChange(async (event) => {
  if (event === "SIGNED_IN") {
    const { data } = await sb.auth.getSession();
    const user = data?.session?.user;
    if (!user) return;
    await sb.from("users").upsert({
      id: user.id,
      email: user.email,
      full_name: user.user_metadata?.full_name || user.user_metadata?.name || user.email,
      role: user.user_metadata?.role || "student",
      language: user.user_metadata?.language || "en"
    });
  }
});

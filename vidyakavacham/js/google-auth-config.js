// Drop-in Google auth helpers for login/signup pages
// Include after supabase.js and auth.js
(function () {
  async function signInWithGoogle() {
    const redirectTo = `${window.location.origin}/dashboard.html`;
    const { error } = await sb.auth.signInWithOAuth({
      provider: "google",
      options: {
        redirectTo,
        queryParams: {
          access_type: "offline",
          prompt: "consent"
        }
      }
    });
    if (error) auth.toast(error.message);
  }

  async function handleOAuthSession() {
    const { data, error } = await sb.auth.getSession();
    if (error) {
      auth.toast(error.message);
      return;
    }
    if (data.session) {
      await auth.ensureProfileRecord();
      if (window.location.pathname.endsWith("/login.html") || window.location.pathname.endsWith("/signup.html")) {
        window.location.href = "dashboard.html";
      }
    }
  }

  window.googleAuth = { signInWithGoogle, handleOAuthSession };
})();

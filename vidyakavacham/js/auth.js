(function(){
function toast(message){let wrap=document.getElementById('toastWrap');if(!wrap){wrap=document.createElement('div');wrap.id='toastWrap';wrap.className='toast-wrap';document.body.appendChild(wrap);}const t=document.createElement('div');t.className='toast fade-in';t.textContent=message;wrap.appendChild(t);setTimeout(()=>t.remove(),3000);}
function xssSafe(v){return String(v??'').replace(/[<>&"']/g,c=>({'<':'&lt;','>':'&gt;','&':'&amp;','"':'&quot;',"'":'&#39;'}[c]));}
async function currentSession(){const {data}=await sb.auth.getSession();return data.session;}
async function requireAuth(roles=[]){const s=await currentSession();if(!s){location.href='login.html';return null;}const {data:u}=await sb.from('users').select('role').eq('id',s.user.id).maybeSingle();if(roles.length&&(!u||!roles.includes(u.role))){toast('Access denied');location.href='dashboard.html';return null;}return s;}
async function signUpWithEmail(p){return sb.auth.signUp({email:p.email,password:p.password,options:{data:{full_name:p.full_name,role:p.role,language:'en'}}});}
async function loginWithEmail(email,password){return sb.auth.signInWithPassword({email,password});}
async function loginWithGoogle(){return sb.auth.signInWithOAuth({provider:'google',options:{redirectTo:`${location.origin}/dashboard.html`}});}
async function forgotPassword(email){return sb.auth.resetPasswordForEmail(email,{redirectTo:`${location.origin}/login.html`});}
async function signOut(){await sb.auth.signOut();location.href='index.html';}
async function ensureProfileRecord(){const s=await currentSession();if(!s)return;const m=s.user.user_metadata||{};await sb.from('users').upsert({id:s.user.id,email:s.user.email,full_name:m.full_name||s.user.email,role:m.role||'student',language:m.language||'en'});}
window.auth={toast,xssSafe,currentSession,requireAuth,signUpWithEmail,loginWithEmail,loginWithGoogle,forgotPassword,signOut,ensureProfileRecord};})();

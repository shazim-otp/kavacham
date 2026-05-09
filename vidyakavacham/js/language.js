(function(){
const KEY="vidya_lang";const FALLBACK="en";const cache={};
async function loadLang(lang){if(cache[lang])return cache[lang];const r=await fetch(`assets/translations/${lang}.json`);const d=await r.json();cache[lang]=d;return d;}
function apply(dict){document.querySelectorAll('[data-i18n]').forEach(el=>{const k=el.dataset.i18n;if(dict[k])el.textContent=dict[k];});document.querySelectorAll('[data-i18n-placeholder]').forEach(el=>{const k=el.dataset.i18nPlaceholder;if(dict[k])el.placeholder=dict[k];});}
async function setLanguage(lang){localStorage.setItem(KEY,lang);apply(await loadLang(lang));}
async function initLanguage(){const select=document.getElementById('langSelect');const lang=localStorage.getItem(KEY)||FALLBACK;if(select){select.value=lang;select.addEventListener('change',e=>setLanguage(e.target.value));}await setLanguage(lang);}
window.lang={initLanguage,setLanguage};})();

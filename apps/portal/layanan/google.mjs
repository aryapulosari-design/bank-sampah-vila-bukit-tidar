// Use the same Supabase REST endpoint as password login. Keep the verifier in this tab only.
const key = (url) => 'rw11:google:' + url;
const encode = (bytes) =>
  btoa(String.fromCharCode(...bytes)).replaceAll('+', '-').replaceAll('/', '_').replace(/=+$/, '');

export async function startGoogle(url) {
  const verifier = encode(crypto.getRandomValues(new Uint8Array(32)));
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(verifier));
  const auth = new URL('/auth/v1/authorize', url);
  auth.search = new URLSearchParams({
    provider: 'google',
    redirect_to: location.origin + location.pathname,
    code_challenge: encode(new Uint8Array(digest)),
    code_challenge_method: 's256',
  });
  sessionStorage.setItem(key(url), verifier);
  location.assign(auth);
}

export function googleCallback(url) {
  const query = new URLSearchParams(location.search);
  const hash = new URLSearchParams(location.hash.slice(1));
  const failed = query.has('error') || hash.has('error');
  if (!query.has('code') && !failed) return null;
  history.replaceState(null, '', location.pathname);
  const verifier = sessionStorage.getItem(key(url));
  sessionStorage.removeItem(key(url));
  if (failed) throw Error('Proses masuk dengan Google dibatalkan atau ditolak.');
  if (!verifier || !query.get('code'))
    throw Error('Tautan sudah tidak berlaku. Mulai lagi di tab ini.');
  return { auth_code: query.get('code'), code_verifier: verifier };
}

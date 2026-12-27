// Runs before first paint, so a saved theme or language never flashes the default one.
// Preferences stay in localStorage. ?lang=ar in the address wins for that visit only.
(() => {
  const root = document.documentElement;
  const saved = key => { try { return localStorage.getItem(key); } catch { return null; } };
  const theme = saved('theme');
  if (theme) root.dataset.theme = theme;
  root.dataset.want = root.dataset.referenceLanguage ??
    new URLSearchParams(location.search).get('lang') ?? saved('lang') ?? 'en';
  if (root.dataset.want === 'en') return;
  root.dataset.translating = ''; // hides the page until page.js has translated it
  setTimeout(() => delete root.dataset.translating, 3000);
})();

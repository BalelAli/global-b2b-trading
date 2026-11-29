const CACHE_NAME = "global-b2b-shell-v1";

// Keep account pages, dashboards, messages and API data network-only.
// Never cache private marketplace or authenticated content.
self.addEventListener("install", () => self.skipWaiting());
self.addEventListener("activate", (event) => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    await Promise.all(keys.filter((key) => key !== CACHE_NAME).map((key) => caches.delete(key)));
    await self.clients.claim();
  })());
});
self.addEventListener("fetch", (event) => {
  const request = event.request;
  const url = new URL(request.url);
  if (request.method !== "GET" || url.origin !== self.location.origin) return;
  if (request.mode === "navigate") {
    event.respondWith(fetch(request).catch(() => new Response(
      "<!doctype html><html lang='en'><meta name='viewport' content='width=device-width,initial-scale=1'><title>Offline</title><body style='font:16px Arial,sans-serif;padding:2rem;color:#102a43'><h1>You are offline</h1><p>Reconnect to the internet to use GLOBAL B2B TRADING. For your security, account pages and messages are not stored offline.</p></body></html>",
      { headers: { "Content-Type": "text/html; charset=utf-8" }, status: 503 }
    )));
  }
});

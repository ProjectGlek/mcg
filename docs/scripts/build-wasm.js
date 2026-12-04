// Loaded only inside a published Godot game. Keep each export's stock loader,
// worklets and game pack local while requesting identical engine bytes at one URL.
(() => {
  const local = new URL('index.wasm', location.href).href;
  const shared = new URL(document.currentScript.dataset.shared, location.href).href;
  const originalFetch = window.fetch.bind(window);

  async function fetchEngine(resource, options) {
    let cache;
    try {
      cache = await window.caches.open('magic-kitty-engines-v1');
      const existing = await cache.match(shared);
      if (existing) return existing;
    } catch { /* Private browsing or storage quotas can disable Cache Storage. */ }
    const response = await originalFetch(resource, options);
    if (cache && response.status === 200 && response.body) {
      const saved = cache.put(shared, response.clone()).catch(() => {});
      // Report download progress normally, but finish after the cache write.
      // Closing the game iframe immediately after launch must not cancel it.
      if (typeof TransformStream === 'function') {
        const stream = response.body.pipeThrough(new TransformStream({ flush: () => saved }));
        return new Response(stream, { headers: response.headers });
      }
      await saved;
    }
    return response;
  }

  window.fetch = (resource, options) => {
    const request = resource instanceof Request;
    const url = new URL(request ? resource.url : resource, document.baseURI);
    if (url.href === local) {
      resource = request ? new Request(shared, resource) : shared;
      if ((options?.method || resource.method || 'GET').toUpperCase() === 'GET') {
        return fetchEngine(resource, options);
      }
    }
    return originalFetch(resource, options);
  };
})();

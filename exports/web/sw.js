/**
 * Service Worker for Mythological Horror: Lanka War
 * Provides offline support, caching, and PWA capabilities
 */

const CACHE_NAME = 'mythological-horror-v1';
const STATIC_ASSETS = [
  '/',
  '/index.html',
  '/manifest.webmanifest',
];

const CACHE_STRATEGIES = {
  // Cache first - for static assets that don't change
  cacheFirst: [
    /\.(js|wasm|pck|png|jpg|jpeg|webp|ogg|mp3|woff|woff2|ttf|json)$/,
  ],
  // Network first - for HTML and dynamic content
  networkFirst: [
    /\.html$/,
    /\/$/,
  ],
  // Stale while revalidate - for manifests
  staleWhileRevalidate: [
    /\.webmanifest$/,
  ],
};

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE_NAME).then((cache) => {
      return cache.addAll(STATIC_ASSETS);
    }).then(() => {
      return self.skipWaiting();
    })
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys().then((cacheNames) => {
      return Promise.all(
        cacheNames
          .filter((name) => name !== CACHE_NAME)
          .map((name) => caches.delete(name))
      );
    }).then(() => {
      return self.clients.claim();
    })
  );
});

function getStrategy(request) {
  const url = new URL(request.url);
  const pathname = url.pathname;
  
  for (const [strategy, patterns] of Object.entries(CACHE_STRATEGIES)) {
    for (const pattern of patterns) {
      if (pattern.test(pathname)) {
        return strategy;
      }
    }
  }
  return 'networkFirst';
}

async function cacheFirst(request) {
  const cache = await caches.open(CACHE_NAME);
  const cached = await cache.match(request);
  
  if (cached) {
    return cached;
  }
  
  try {
    const response = await fetch(request);
    if (response.ok) {
      cache.put(request, response.clone());
    }
    return response;
  } catch (error) {
    return new Response('Offline', { status: 503 });
  }
}

async function networkFirst(request) {
  const cache = await caches.open(CACHE_NAME);
  
  try {
    const response = await fetch(request);
    if (response.ok) {
      cache.put(request, response.clone());
    }
    return response;
  } catch (error) {
    const cached = await cache.match(request);
    if (cached) {
      return cached;
    }
    return new Response('Offline', { status: 503 });
  }
}

async function staleWhileRevalidate(request) {
  const cache = await caches.open(CACHE_NAME);
  const cached = await cache.match(request);
  
  const fetchPromise = fetch(request).then((response) => {
    if (response.ok) {
      cache.put(request, response.clone());
    }
    return response;
  }).catch(() => cached);
  
  return cached || fetchPromise;
}

self.addEventListener('fetch', (event) => {
  const { request } = event;
  const strategy = getStrategy(request);
  
  let responsePromise;
  switch (strategy) {
    case 'cacheFirst':
      responsePromise = cacheFirst(request);
      break;
    case 'networkFirst':
      responsePromise = networkFirst(request);
      break;
    case 'staleWhileRevalidate':
      responsePromise = staleWhileRevalidate(request);
      break;
    default:
      responsePromise = networkFirst(request);
  }
  
  event.respondWith(responsePromise);
});

// Background sync for save data (when online)
self.addEventListener('sync', (event) => {
  if (event.tag === 'sync-saves') {
    event.waitUntil(syncSaves());
  }
});

async function syncSaves() {
  // This would sync local IndexedDB saves to Cloudflare KV
  // Implementation depends on the game's save system integration
  console.log('Background sync triggered for saves');
}

// Push notifications (future)
self.addEventListener('push', (event) => {
  if (event.data) {
    const data = event.data.json();
    const options = {
      body: data.body,
      icon: '/assets/icons/icon-192.png',
      badge: '/assets/icons/badge-72.png',
      vibrate: [100, 50, 100],
      data: {
        url: data.url || '/'
      }
    };
    event.waitUntil(
      self.registration.showNotification(data.title, options)
    );
  }
});

self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  event.waitUntil(
    clients.matchAll({ type: 'window' }).then((clientList) => {
      for (const client of clientList) {
        if (client.url === event.notification.data.url && 'focus' in client) {
          return client.focus();
        }
      }
      if (clients.openWindow) {
        return clients.openWindow(event.notification.data.url);
      }
    })
  );
});

// Message handling from main thread
self.addEventListener('message', (event) => {
  if (event.data && event.data.type === 'SKIP_WAITING') {
    self.skipWaiting();
  }
  
  if (event.data && event.data.type === 'CACHE_SAVE') {
    // Cache a save file for offline access
    const saveData = event.data.saveData;
    const saveId = event.data.saveId;
    
    const response = new Response(JSON.stringify(saveData), {
      headers: { 'Content-Type': 'application/json' }
    });
    
    caches.open(CACHE_NAME).then((cache) => {
      cache.put(`/api/saves/${saveId}`, response);
    });
  }
});

console.log('Mythological Horror Service Worker loaded');
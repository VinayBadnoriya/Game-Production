/**
 * Cloudflare Worker for Mythological Horror: Lanka War
 * Handles save data sync via Cloudflare KV
 * Provides CORS headers and rate limiting
 */

const SAVE_KV_NAMESPACE = 'SAVE_DATA';
const MAX_SAVE_SIZE = 1024 * 1024; // 1MB
const RATE_LIMIT_WINDOW = 60 * 1000; // 1 minute
const MAX_REQUESTS_PER_WINDOW = 30;

const rateLimitMap = new Map();

function getClientId(request) {
  // Use CF-Connecting-IP or fallback
  return request.headers.get('CF-Connecting-IP') || 
         request.headers.get('X-Forwarded-For') || 
         'unknown';
}

function checkRateLimit(clientId) {
  const now = Date.now();
  const windowStart = now - RATE_LIMIT_WINDOW;
  
  if (!rateLimitMap.has(clientId)) {
    rateLimitMap.set(clientId, []);
  }
  
  const requests = rateLimitMap.get(clientId).filter(t => t > windowStart);
  
  if (requests.length >= MAX_REQUESTS_PER_WINDOW) {
    return false;
  }
  
  requests.push(now);
  rateLimitMap.set(clientId, requests);
  return true;
}

function corsHeaders() {
  return {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type, Authorization',
    'Access-Control-Max-Age': '86400',
  };
}

async function handleSaveGet(request, env, saveId) {
  const clientId = getClientId(request);
  
  if (!checkRateLimit(clientId)) {
    return new Response(JSON.stringify({ error: 'Rate limited' }), {
      status: 429,
      headers: { ...corsHeaders(), 'Content-Type': 'application/json' }
    });
  }
  
  try {
    const saveData = await env[SAVE_KV_NAMESPACE].get(`save_${saveId}`, { type: 'json' });
    
    if (!saveData) {
      return new Response(JSON.stringify({ error: 'Save not found' }), {
        status: 404,
        headers: { ...corsHeaders(), 'Content-Type': 'application/json' }
      });
    }
    
    return new Response(JSON.stringify(saveData), {
      status: 200,
      headers: { ...corsHeaders(), 'Content-Type': 'application/json' }
    });
  } catch (error) {
    return new Response(JSON.stringify({ error: 'Internal error' }), {
      status: 500,
      headers: { ...corsHeaders(), 'Content-Type': 'application/json' }
    });
  }
}

async function handleSavePost(request, env, saveId) {
  const clientId = getClientId(request);
  
  if (!checkRateLimit(clientId)) {
    return new Response(JSON.stringify({ error: 'Rate limited' }), {
      status: 429,
      headers: { ...corsHeaders(), 'Content-Type': 'application/json' }
    });
  }
  
  try {
    const body = await request.json();
    
    // Validate save data structure
    if (!body || typeof body !== 'object') {
      return new Response(JSON.stringify({ error: 'Invalid save data' }), {
        status: 400,
        headers: { ...corsHeaders(), 'Content-Type': 'application/json' }
      });
    }
    
    // Check size
    const bodyStr = JSON.stringify(body);
    if (bodyStr.length > MAX_SAVE_SIZE) {
      return new Response(JSON.stringify({ error: 'Save data too large' }), {
        status: 413,
        headers: { ...corsHeaders(), 'Content-Type': 'application/json' }
      });
    }
    
    // Add metadata
    const saveData = {
      ...body,
      _meta: {
        savedAt: Date.now(),
        clientId,
        version: body.version || 1
      }
    };
    
    await env[SAVE_KV_NAMESPACE].put(`save_${saveId}`, JSON.stringify(saveData));
    
    return new Response(JSON.stringify({ success: true, saveId }), {
      status: 200,
      headers: { ...corsHeaders(), 'Content-Type': 'application/json' }
    });
  } catch (error) {
    return new Response(JSON.stringify({ error: 'Invalid JSON' }), {
      status: 400,
      headers: { ...corsHeaders(), 'Content-Type': 'application/json' }
    });
  }
}

async function handleSaveDelete(request, env, saveId) {
  const clientId = getClientId(request);
  
  if (!checkRateLimit(clientId)) {
    return new Response(JSON.stringify({ error: 'Rate limited' }), {
      status: 429,
      headers: { ...corsHeaders(), 'Content-Type': 'application/json' }
    });
  }
  
  await env[SAVE_KV_NAMESPACE].delete(`save_${saveId}`);
  
  return new Response(JSON.stringify({ success: true }), {
    status: 200,
    headers: { ...corsHeaders(), 'Content-Type': 'application/json' }
  });
}

async function handleListSaves(request, env) {
  const clientId = getClientId(request);
  
  if (!checkRateLimit(clientId)) {
    return new Response(JSON.stringify({ error: 'Rate limited' }), {
      status: 429,
      headers: { ...corsHeaders(), 'Content-Type': 'application/json' }
    });
  }
  
  try {
    const list = await env[SAVE_KV_NAMESPACE].list({ prefix: 'save_' });
    
    const saves = [];
    for (const key of list.keys) {
      const saveId = key.name.replace('save_', '');
      const meta = await env[SAVE_KV_NAMESPACE].get(key.name, { type: 'json' });
      if (meta && meta._meta) {
        saves.push({
          id: saveId,
          savedAt: meta._meta.savedAt,
          version: meta._meta.version,
          act: meta.current_act || 1,
          playtime: meta.playtime || 0
        });
      }
    }
    
    return new Response(JSON.stringify({ saves }), {
      status: 200,
      headers: { ...corsHeaders(), 'Content-Type': 'application/json' }
    });
  } catch (error) {
    return new Response(JSON.stringify({ error: 'Internal error' }), {
      status: 500,
      headers: { ...corsHeaders(), 'Content-Type': 'application/json' }
    });
  }
}

export default {
  async fetch(request, env, ctx) {
    const url = new URL(request.url);
    const path = url.pathname;
    
    // Handle CORS preflight
    if (request.method === 'OPTIONS') {
      return new Response(null, {
        status: 204,
        headers: corsHeaders()
      });
    }
    
    // Save API routes
    if (path.startsWith('/api/saves/')) {
      const saveId = path.replace('/api/saves/', '');
      
      switch (request.method) {
        case 'GET':
          return handleSaveGet(request, env, saveId);
        case 'POST':
        case 'PUT':
          return handleSavePost(request, env, saveId);
        case 'DELETE':
          return handleSaveDelete(request, env, saveId);
        default:
          return new Response(JSON.stringify({ error: 'Method not allowed' }), {
            status: 405,
            headers: { ...corsHeaders(), 'Content-Type': 'application/json' }
          });
      }
    }
    
    // List all saves
    if (path === '/api/saves' && request.method === 'GET') {
      return handleListSaves(request, env);
    }
    
    // Health check
    if (path === '/api/health') {
      return new Response(JSON.stringify({ status: 'ok', timestamp: Date.now() }), {
        status: 200,
        headers: { ...corsHeaders(), 'Content-Type': 'application/json' }
      });
    }
    
    // Not found
    return new Response(JSON.stringify({ error: 'Not found' }), {
      status: 404,
      headers: { ...corsHeaders(), 'Content-Type': 'application/json' }
    });
  }
};
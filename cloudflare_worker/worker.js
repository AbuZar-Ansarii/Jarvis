/**
 * Zero AI Proxy — Cloudflare Worker
 *
 * Receives OpenAI-compatible /chat/completions requests from the Zero app,
 * hides real API keys in environment variables, and rotates between
 * multiple keys automatically when one hits its rate limit.
 *
 * SETUP:
 * 1. Create a new Cloudflare Worker at https://dash.cloudflare.com
 * 2. Paste this entire file as the worker script.
 * 3. Add these environment variables (Settings → Variables):
 *    - GEMINI_KEYS:  comma-separated Gemini API keys
 *                    e.g. "AIzaSyA...,AIzaSyB...,AIzaSyC..."
 *    - GROQ_KEYS:    comma-separated Groq API keys
 *                    e.g. "gsk_abc123,gsk_def456,gsk_ghi789"
 * 4. Deploy and copy your Worker URL (e.g. https://zero-proxy.tu-usuario.workers.dev)
 * 5. Paste that URL in settings_service.dart → defaultBridgeProxyUrl
 *
 * SUPPORTED MODELS (sent by the app in the "model" field):
 *   - "gemini-2.5-flash"  → Google Gemini 2.5 Flash (default, fastest)
 *   - "gemini-2.0-flash"  → Google Gemini 2.0 Flash
 *   - "gemini-*"          → Any Gemini model → routes to Gemini API
 *   - "llama-*" / "groq-*" / "llama3*" → routes to Groq API
 *   - Everything else defaults to Gemini
 */

export default {
  async fetch(request, env) {
    // CORS preflight
    if (request.method === 'OPTIONS') {
      return new Response(null, {
        status: 204,
        headers: corsHeaders(),
      });
    }

    // Only POST to /chat/completions
    const url = new URL(request.url);
    if (request.method !== 'POST' || !url.pathname.endsWith('/chat/completions')) {
      return jsonResponse({ error: 'Only POST /chat/completions is supported' }, 404);
    }

    let body;
    try {
      body = await request.json();
    } catch {
      return jsonResponse({ error: 'Invalid JSON body' }, 400);
    }

    const model = (body.model || 'gemini-2.5-flash').toLowerCase();
    const isGroq = model.startsWith('llama') || model.startsWith('groq') || model.includes('llama');

    // Pick provider
    const { endpoint, apiKey, actualModel } = isGroq
      ? pickGroq(env, model)
      : pickGemini(env, model);

    if (!apiKey) {
      return jsonResponse({
        error: `No API keys configured for ${isGroq ? 'Groq' : 'Gemini'}. Add ${isGroq ? 'GROQ_KEYS' : 'GEMINI_KEYS'} to your Worker environment variables.`
      }, 500);
    }

    // Build upstream request
    body.model = actualModel;
    const upstreamHeaders = {
      'Content-Type': 'application/json',
    };

    if (isGroq) {
      upstreamHeaders['Authorization'] = `Bearer ${apiKey}`;
    }

    const upstreamUrl = isGroq
      ? endpoint
      : `${endpoint}?key=${apiKey}`;

    // Forward to upstream
    let upstream;
    try {
      upstream = await fetch(upstreamUrl, {
        method: 'POST',
        headers: upstreamHeaders,
        body: JSON.stringify(body),
      });
    } catch (e) {
      return jsonResponse({ error: `Upstream request failed: ${e.message}` }, 502);
    }

    // If rate limited (429), try the next key
    if (upstream.status === 429) {
      const retryResult = isGroq
        ? await retryWithNextKey(env, 'GROQ_KEYS', model, body, true)
        : await retryWithNextKey(env, 'GEMINI_KEYS', model, body, false);
      if (retryResult) return retryResult;
    }

    // Stream or return the response
    const responseHeaders = {
      ...corsHeaders(),
      'Content-Type': upstream.headers.get('Content-Type') || 'application/json',
    };

    return new Response(upstream.body, {
      status: upstream.status,
      headers: responseHeaders,
    });
  }
};

// ---------------------------------------------------------------------------
// Provider selection with round-robin key rotation
// ---------------------------------------------------------------------------

let geminiKeyIndex = 0;
let groqKeyIndex = 0;

function parseKeys(env, envVar) {
  const raw = env[envVar] || '';
  return raw.split(',').map(k => k.trim()).filter(k => k.length > 0);
}

function pickGemini(env, model) {
  const keys = parseKeys(env, 'GEMINI_KEYS');
  if (keys.length === 0) return { endpoint: '', apiKey: null, actualModel: model };
  const key = keys[geminiKeyIndex % keys.length];
  geminiKeyIndex++;
  const actualModel = model.startsWith('gemini-') ? model : 'gemini-2.5-flash';
  return {
    endpoint: 'https://generativelanguage.googleapis.com/v1beta/openai/chat/completions',
    apiKey: key,
    actualModel,
  };
}

function pickGroq(env, model) {
  const keys = parseKeys(env, 'GROQ_KEYS');
  if (keys.length === 0) return { endpoint: '', apiKey: null, actualModel: model };
  const key = keys[groqKeyIndex % keys.length];
  groqKeyIndex++;
  let actualModel = model;
  if (model === 'groq' || model === 'llama' || model === 'groq-llama') {
    actualModel = 'llama-3.3-70b-versatile';
  } else if (model.startsWith('groq-')) {
    actualModel = model.replace('groq-', '');
  }
  return {
    endpoint: 'https://api.groq.com/openai/v1/chat/completions',
    apiKey: key,
    actualModel,
  };
}

async function retryWithNextKey(env, envVar, model, body, isGroq) {
  const keys = parseKeys(env, envVar);
  if (keys.length <= 1) return null;

  for (let attempt = 0; attempt < Math.min(keys.length - 1, 3); attempt++) {
    const { endpoint, apiKey, actualModel } = isGroq
      ? pickGroq(env, model)
      : pickGemini(env, model);
    if (!apiKey) return null;

    body.model = actualModel;
    const headers = { 'Content-Type': 'application/json' };
    if (isGroq) headers['Authorization'] = `Bearer ${apiKey}`;
    const url = isGroq ? endpoint : `${endpoint}?key=${apiKey}`;

    try {
      const res = await fetch(url, {
        method: 'POST',
        headers,
        body: JSON.stringify(body),
      });
      if (res.status !== 429) {
        return new Response(res.body, {
          status: res.status,
          headers: { ...corsHeaders(), 'Content-Type': res.headers.get('Content-Type') || 'application/json' },
        });
      }
    } catch {
      continue;
    }
  }
  return null;
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

function corsHeaders() {
  return {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'POST, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type, Authorization',
  };
}

function jsonResponse(obj, status = 200) {
  return new Response(JSON.stringify(obj), {
    status,
    headers: { ...corsHeaders(), 'Content-Type': 'application/json' },
  });
}

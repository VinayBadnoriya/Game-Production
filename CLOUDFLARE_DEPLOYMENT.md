# Cloudflare Pages Deployment Guide

## Overview

This document describes how to deploy Mythological Horror: Lanka War to Cloudflare Pages for testing and production.

## Architecture

```
GitHub Repository
       │
       ▼
GitHub Actions (CI/CD)
       │
       ├── Build & Test (Godot 4.2.2 + GUT)
       │   ├── Run all unit tests
       │   ├── Security scan (no eval, no secrets)
       │   └── Export Web (WebAssembly + WebGL2)
       │
       ├── Deploy Preview (Pull Requests)
       │   └── Cloudflare Pages Preview Deployment
       │
       ├── Deploy Staging (develop branch)
       │   └── Cloudflare Pages Staging Environment
       │
       └── Deploy Production (main branch)
           └── Cloudflare Pages Production Environment
```

## Quick Start

### 1. Prerequisites

- Cloudflare account
- GitHub repository with this code
- Godot 4.2.2 export templates installed (handled by CI)

### 2. Cloudflare Setup

#### Create KV Namespaces (for save data sync)

```bash
# Install Wrangler CLI
npm install -g wrangler

# Login
wrangler login

# Create KV namespaces
wrangler kv:namespace create "SAVE_DATA"
wrangler kv:namespace create "SAVE_DATA" --preview
```

Note the returned IDs and add them to `wrangler.toml` and GitHub Secrets.

#### Create Cloudflare Pages Project

1. Go to Cloudflare Dashboard > Pages > Create a project
2. Connect to GitHub repository
3. Configure:
   - **Project name**: `mythological-horror`
   - **Build command**: `echo "Using pre-built export"`
   - **Build output directory**: `exports/web`
   - **Root directory**: `/`

### 3. GitHub Secrets

Add these secrets to your GitHub repository (Settings > Secrets and variables > Actions):

| Secret | Description |
|--------|-------------|
| `CLOUDFLARE_API_TOKEN` | API token with Pages:Edit, KV:Edit permissions |
| `CLOUDFLARE_ACCOUNT_ID` | Your Cloudflare account ID |
| `CLOUDFLARE_KV_NAMESPACE_ID` | Production KV namespace ID |
| `CLOUDFLARE_KV_PREVIEW_NAMESPACE_ID` | Preview KV namespace ID |

#### Creating the API Token

1. Go to Cloudflare Dashboard > My Profile > API Tokens
2. Create Custom Token with:
   - **Permissions**: Account > Cloudflare Pages > Edit, Account > Workers KV Storage > Edit
   - **Account Resources**: Include your account
   - **Zone Resources**: All zones (or specific if using custom domain)

### 4. Deployment Flow

#### Pull Request (Preview)

```
1. Developer opens PR
2. GitHub Actions runs build-and-test job
3. If tests pass, deploy-preview job runs
4. Cloudflare Pages creates preview deployment
5. Preview URL posted as PR comment
6. Team tests at: https://preview-N.mythological-horror.pages.dev
```

#### Develop Branch (Staging)

```
1. Developer merges to develop
2. GitHub Actions runs build-and-test job
3. deploy-develop job runs
4. Cloudflare Pages deploys to staging
5. URL: https://develop.mythological-horror.pages.dev
```

#### Main Branch (Production)

```
1. Developer merges to main (or tags release)
2. GitHub Actions runs build-and-test job
3. deploy-production job runs
4. Cloudflare Pages deploys to production
5. URL: https://mythological-horror.pages.dev
```

## File Structure for Cloudflare

```
exports/web/
├── index.html              # Godot web export entry point
├── *.js                    # Godot JavaScript glue code
├── *.wasm                  # WebAssembly binary
├── *.pck                   # Game data pack
├── _headers                # Security headers & caching
├── _redirects              # SPA routing
├── _worker.js              # Cloudflare Worker for save sync
├── manifest.webmanifest    # PWA manifest
├── sw.js                   # Service Worker (offline support)
├── assets/
│   ├── icons/              # PWA icons (72-512px)
│   └── screenshots/        # Store screenshots
└── ...                     # Other game assets
```

## Security Headers (`_headers`)

Applied to all responses:
- `X-Frame-Options: DENY`
- `X-Content-Type-Options: nosniff`
- `Referrer-Policy: strict-origin-when-cross-origin`
- `Permissions-Policy: restrictive`
- `Content-Security-Policy`: Configured for Godot WebAssembly

## Caching Strategy

| Asset Type | Cache-Control |
|------------|---------------|
| JS, WASM, PCK, images, audio, fonts | `public, max-age=31536000, immutable` |
| HTML, JSON, manifest | `public, max-age=0, must-revalidate` |
| Service Worker | `public, max-age=0, must-revalidate` |

## PWA Features

- **Offline Support**: Service Worker caches all assets
- **Installable**: Web manifest with icons and shortcuts
- **Fullscreen**: Landscape orientation lock for gameplay
- **Background Sync**: Save data sync when online

## Save Data Sync (Cloudflare Worker)

The `_worker.js` provides a REST API for cross-device save synchronization:

```
GET    /api/saves/:id     # Get save data
POST   /api/saves/:id     # Save data
DELETE /api/saves/:id     # Delete save
GET    /api/saves         # List all saves
GET    /api/health        # Health check
```

### Rate Limiting
- 30 requests per minute per IP
- Returns 429 when exceeded

### KV Storage
- Saves stored with 1MB size limit
- Metadata includes timestamp, version, act, playtime

## Local Testing

### Test Cloudflare Worker Locally

```bash
# Install Wrangler
npm install -g wrangler

# Start local dev server
wrangler pages dev exports/web --kv SAVE_DATA --binding SAVE_DATA
```

### Test Service Worker

```bash
# Serve locally with HTTPS (required for SW)
npx serve exports/web --ssl-cert localhost.pem --ssl-key localhost-key.pem
```

Or use `wrangler pages dev` which provides HTTPS automatically.

## Troubleshooting

### Common Issues

| Issue | Solution |
|-------|----------|
| WASM not loading | Check CSP allows `wasm-unsafe-eval` |
| Service Worker not registering | Must serve over HTTPS (or localhost) |
| Save sync failing | Check KV namespace binding and permissions |
| Assets 404 | Verify `_redirects` passes through asset paths |
| CORS errors | Worker includes CORS headers for `/api/*` |

### Debugging

1. Check Cloudflare Pages deployment logs
2. Check Worker logs: `wrangler tail`
3. Browser DevTools > Application > Service Workers
4. Browser DevTools > Network > Check headers

## Performance Optimization

### Already Configured
- Brotli compression (automatic on Cloudflare)
- HTTP/3 (automatic)
- Edge caching (global CDN)
- Image optimization (if using Cloudflare Images)

### Recommended
- Enable Cloudflare Polish for images
- Enable Cloudflare Mirage for mobile
- Use Cloudflare Zaraz for analytics

## Monitoring

### Cloudflare Analytics
- Requests, bandwidth, errors
- Core Web Vitals (LCP, INP, CLS)

### Custom Monitoring
- Worker error tracking
- Save sync success/failure rates
- PWA install rate

## Rollback

Instant rollback via Cloudflare Dashboard:
1. Go to Pages > mythological-horror > Deployments
2. Click "Rollback" on previous deployment
3. Or CLI: `wrangler pages deployment rollback`

## Cost Estimation

Cloudflare Pages Free Tier:
- Unlimited sites
- Unlimited requests
- Unlimited bandwidth
- 500 builds/month
- 1 GB KV storage
- 100,000 KV reads/day
- 1,000 KV writes/day

For a game with moderate traffic, the free tier should be sufficient.

## Support

- Cloudflare Pages Documentation: https://developers.cloudflare.com/pages/
- Cloudflare Workers Documentation: https://developers.cloudflare.com/workers/
- Godot Web Export: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html
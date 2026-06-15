# Cynep — Company Website

Multi-page marketing site for **Cynep**, an IT services company focused on Cloud / DevOps and AI/ML engineering.

## Pages

| Page | File |
|---|---|
| Home | [`index.html`](index.html) |
| Services — *What we do* | [`services.html`](services.html) |
| Products | [`products.html`](products.html) |
| Mobile Apps | [`apps.html`](apps.html) |
| Process — *How we work* | [`process.html`](process.html) |

Shared styles live in [`styles.css`](styles.css).

## Stack

Plain HTML + CSS — no build step, no JavaScript framework. Designed to be mobile-first and easy to deploy anywhere static files can be served (GitHub Pages, Netlify, Cloudflare Pages, S3, etc.).

- Typography: Space Grotesk (display), Manrope (body), Fraunces (accent italics) — loaded via Google Fonts
- Single shared stylesheet `styles.css`
- One small inline `<script>` per page for the mobile nav toggle

## Running locally

Just open `index.html` in a browser. For nicer URLs / live reload:

```bash
# Python 3
python -m http.server 8000

# Node
npx serve .
```

Then visit <http://localhost:8000>.

## Deploying to GitHub Pages

In repo settings → Pages → set source to `main` branch, root folder. The site will be live at `https://<your-username>.github.io/cynep-website/`.

## Deploying to Azure (Storage + CDN, via Terraform + Azure DevOps)

Full CI/CD pipeline lives in [`azure-pipelines.yml`](azure-pipelines.yml); infrastructure-as-code lives in [`infra/`](infra/). See **[AZURE.md](AZURE.md)** for the full setup guide (bootstrap, service connections, variable groups, pipeline wiring).

## Customizing

- **Brand colors / radius / spacing**: edit the `:root` CSS variables at the top of [`styles.css`](styles.css).
- **Copy & contact info**: search the HTML files for `hello@cynep.com` and `+1 (234) 567-890` — swap with real details.
- **Product / app names**: currently placeholders (CynepShield, CynepFlow, CynepLens, CynepPay, CynepWatch) — rename inline.

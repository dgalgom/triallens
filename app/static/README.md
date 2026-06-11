# `app/static/` — branding & theme assets

Files here are served by rhino at `/static/`. They are the per-client
look-and-feel surface; nothing here affects analytic logic.

## Contents

| Path | Purpose |
|---|---|
| `scss/triallens.scss` | Custom theme layer compiled on top of bslib's Bootstrap 5 defaults (navbar, cards, value boxes, tables, status pills). Injected by `app/logic/app_setup.R::tl_theme()`. |
| `logo.svg` | Default brand mark shown in the navbar. Replace with the client's logo. |

## Re-branding a deployment

All branding is driven by `config/study.yml` — no code edits required:

```yaml
branding:
  logo: "app/static/logo.svg"   # or a client PNG/SVG; "" falls back to an icon
  primary_color: "#1B5E61"      # navbar + accents
  secondary_color: "#C8A84B"    # navbar underline + highlights
  font_base: "Inter"            # body font (Google Fonts)
  font_heading: "Inter"         # heading font
  font_code: "JetBrains Mono"   # monospace / code font
```

`primary_color` / `secondary_color` flow into the Sass theme as Bootstrap
`$primary` / `$secondary`; the SCSS layer reads them, so the whole UI
(navbar gradient, active tabs, buttons, links) re-skins from those two values.

To go further (spacing, component overrides), edit `scss/triallens.scss`; it is
plain Sass with access to all Bootstrap variables.

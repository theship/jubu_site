# ReadMe

Built with [mkdocs-material](https://github.com/squidfunk/mkdocs-material)

## install

```
python -m venv .venv
source .venv/bin/activate
pip install -r /path/to/requirements.txt
```

## Overrides

Custom overrides are in `docs/.overrides`

## SCSS for CSS

In VSCode:

```
sass --watch docs/assets/stylesheets/custom.scss:docs/assets/stylesheets/custom.css
```

Watches and rebuilds CSS.

## Local runs

```
mkdocs serve --watch-theme
```

runs local build at <http://127.0.0.1:8000>
## Build

```
mkdocs build
```

builds to `/site`

## Deploy

The live site is **not** deployed by CI. The workflows in `.github/workflows/`
only trigger on a `master` branch, which this repo does not have, so nothing in
GitHub Actions publishes anything. Deployment is an upload of `site/` to shared
hosting.

Credentials live in `.env.local` (gitignored). Copy the template and fill it in:

```
cp .env.local.example .env.local && chmod 600 .env.local
```

Then build and upload:

```
mkdocs build
tools/deploy.sh list     # what is on the server now
tools/deploy.sh dryrun   # what would transfer; writes nothing
tools/deploy.sh push     # upload
```

Always run `dryrun` before `push`.

`tools/deploy.sh` contains no credentials; it reads `.env.local` at runtime and
passes the password to `lftp` via `LFTP_PASSWORD`, so it never appears in `ps`
or shell history. Requires `lftp` (`brew install lftp`).

**The upload does not delete.** `public_html` also holds files mkdocs does not
generate, including `.well-known/` (SSL renewal) and `cgi-bin/`. Mirroring with
`--delete` would remove them and can break HTTPS. Check `tools/deploy.sh list`
before ever changing that.

## TODO

- **Trim the build cruft.** `mkdocs build` publishes a lot that is not this
  site, inherited from the mkdocs-material fork: ~50 theme documentation
  screenshots under `assets/screenshots/`, the TypeScript sources under
  `assets/javascripts/components/`, the `.scss` sources and `custom.css.map`
  alongside the compiled CSS, the `schema/` tree, and the `zelda-*.png` demo
  images. That is most of the ~29MB each deploy pushes, and the SCSS sources
  and source maps are served publicly. None of it is referenced by any page.
- **`custom.css.map` is stale.** `custom.css` has been hand-edited since the
  last `sass` run, so the map's line numbers are wrong. Running the sass watcher
  once regenerates it. Devtools-only impact.
- **Two pre-existing markup defects** remain in older portfolio pages: an
  unclosed `<ul>` in `docs/portfolio/adobe-developer-focused.md` and a stray
  `</a>` in `docs/portfolio/abevy-making-social-impact.md`.
- **`docs/portfolio/abevy-making-social-impact.md` has a duplicated paragraph**
  (the B Corp mission statement appears twice, back to back).
- **`allostasis-engagements.png`** is no longer referenced by any page.

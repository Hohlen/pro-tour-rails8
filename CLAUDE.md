# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A from-scratch Rails 8 rewrite of the Pro Tour Fantasy Golf marketing/ordering site (protourfantasygolf.com),
replacing the Rails 2.3 (LTS fork) app that lives in the sibling `pro-tour-v2.0` repo. This app is now the live site
(since November 2026). The old repo was the spec for this rewrite's
behavior and visual design (its pages were fully restyled just before this migration started), since nothing
else documents the `Order`/`EmailMsg` validation rules or the reCAPTCHA/Postmark integrations.

This is **not** the game itself: drafting, lineups and standings live in `fantasy-golf` /
`fantasy-golf-rails8`. This site is static-ish pages, a flat-file Leagues listing, and two plain-Ruby form
objects posted to controllers (Contact Us, Order Now).

Same migration pattern as `storks-now-rails8` (read its CLAUDE.md for the conventions this repo borrows) and
`fantasy-golf-rails8`. Like storks-now, this site has **no database at all**: Active Record, Active Storage and
Solid Cache/Queue/Cable are skipped entirely rather than ported.

## Current status

Phase 0 (scaffold) complete: Rails 8.1 on Ruby 3.4.13 with Propshaft, importmap, Turbo and Stimulus (no jQuery);
Bootstrap 5.3 vendored (`vendor/assets/stylesheets/bootstrap.min.css`, `app/assets/javascripts/vendor/`) with
Bootstrap Icons served from `public/vendor/bootstrap-icons/`; shared layout, nav bar, footer, sidebar logo card
(`layouts/_right_logo`), flash alerts, hero and button styles. (Pages not yet ported rendered a placeholder
until their phase; none are left.) Paths match legacy's exactly
(`/game_formats`, `/rules/one_and_done`, `/leagues/by_league_name`, ...) so bookmarks, `public/sitemap.xml` and
`public/robots.txt` (copied verbatim) stay valid.

Phase 1 (static pages) complete: Home (Bootstrap 5's native carousel), Game Formats, Features, Pricing, FAQs, Legal,
Screenshots, the three Rules pages, Commissioner's Corner, Match Play, Announcement and Version are all ported, with
the rendered text of each diffed against legacy's (the only differences are the ones listed below). Notes:
- FAQs and Legal share `shared/_accordion_item` and `accordion_controller.js` (Expand All/Collapse All; the buttons
  are `<button type="button">`, not `<a href="#">`, so Turbo Drive doesn't treat them as page visits). Panels are
  deliberately *not* tied together with `data-bs-parent`: legacy let several stay open, and Expand All needs that.
  Legal sections take an `icon:` and an `accent:` (blue = how the game works, green = privacy and accounts, red =
  conduct and technical liability, purple = disputes and the disclaimer); FAQs stay plain and numbered.
- Screenshots' lightbox is a native `<dialog>` (`gallery_lightbox_controller.js`, adapted from storks-now-rails8) with
  Colorbox's caption, "image X of N" counter and click-the-backdrop-to-close.
- `base.css` restores legacy's Bootstrap 3 base look on top of Bootstrap 5 (14px Helvetica, blue links that only
  underline on hover, 10px paragraph/list spacing, cards inheriting the page's purple). Without it every untouched
  line of text is bigger and looser than legacy's. `navbar.css` sets Bootstrap's `--bs-navbar-nav-link-padding-x`
  rather than padding on `.nav-link`, which Bootstrap's own more specific rule would override; the nav links now
  match legacy's positions and widths to the pixel. `html { scroll-padding-top }` keeps in-page links (the Rules
  pages' "More...") from landing behind the sticky navbar.
- `obfuscated_mail_to` reproduces Rails 2's `mail_to(..., encode: "hex")` (dropped in Rails 4).
- `AppVersion` replaces legacy's `config/initializers/app_version.rb`: reads the `REVISION`/`REVISION_TIME` files
  Capistrano writes, falling back to "Unknown" (and treating an empty or non-numeric `REVISION_TIME` as unknown rather
  than 1970); times are shown in the app's time zone. The files are gitignored.
- Error pages: `config.exceptions_app = routes`; `ErrorsController` renders 404 inside the site layout (replacing
  legacy's catch-all route and `home#unknown_request`) and serves `public/422.html`/`500.html` for the others.
  In development Rails still shows its own debug page, so the 404 page only appears in production-like runs.
  Its tests turn `show_detailed_exceptions` off; the 500/422 ones are controller tests because an integration GET
  of `/500` is answered by the static-file middleware before routing.
- `config.time_zone` is Central, as legacy's server was.
- Deliberate differences from legacy's content: FAQ #13's "Features" link now points at Features (legacy's pointed at
  Game Formats); Commissioner's Corner's stray empty `<b></b>` before "don't mark PTFG emails as spam" is fixed so
  the phrase is bold; Screenshots' hint says the viewer's X is "in the corner" (it's top-right here, bottom-right in
  Colorbox); legacy's commented-out blocks (old Commissioner's Corner items, the Prizes screenshot, Commish
  Home/League Settings entries) weren't ported -- they remain in `pro-tour-v2.0`. Legal's copy is verbatim,
  including its typos ("Therfore", "responsibily", "articipant").

Phase 2 (Leagues) complete: `LeagueListing` (one parsed line of `league_listings.txt`) and `LeagueDirectory` (loads the
file, picks which listings are shown, and sorts them five ways) in `app/models`, a one-action-per-ordering
`LeaguesController` (`/leagues`, `/leagues/by_league_name|by_league_id|by_start_date|by_format`, same URLs as legacy,
plus a redirect from `/leagues/index`, which legacy's dropdown sent for "Default"), and `sort_select_controller.js`
for the dropdown (legacy's inline `onchange`). The page is one blue table headed "<season> Leagues" with a league
count -- legacy had separate Public and Private tables. Every league is private now, so the file has **no
public/private flag**: each line is 12 pipe-delimited fields (`LEAGUE ID|Name|since|start|end|format|fee|url|accepting
new players|prior season teams|prior season prizes|prior season prize pool`, written by fantasy-golf-rails8's
`server_scripts/generate_leagues_list.rb`; a line with only the first eight still parses, as not accepting) and
every line is listed (the "Summer" pool included, like any other). A line in the old 9-field format, with a leading
`private|`/`public|`, doesn't parse and is skipped and logged, so the file has to be converted. With the real
69-league file all five orderings produced the same rows, order, links and tooltips as legacy's Private table.
- The page serves two audiences, people finding their league and people seeing how big PTFG is, so it has a live
  search box (`league_filter_controller.js`) and a stat line under the intro (league count, and `SITE_FOUNDED_YEAR`).
  The search filters the rows the server already rendered: every word typed must appear in a row's `data-search`
  (name, id, format, lowercased), the header count becomes "12 of 69 leagues", and the # column and zebra stripes are
  renumbered/re-striped over the visible rows (the table's `:nth-child` stripes would count hidden ones, so the
  stripe is a `lgRowAlt` class, not `.table-striped`). The box is rendered `hidden` and shown by the controller, so
  the page is complete without JavaScript. No game-formats stat: the site advertises four formats but listings use
  three.
- The header's season is `CurrentSeason.year`, which rolls over on Nov 1; the table isn't filtered by season, so a
  file that still lists earlier seasons' leagues shows them under that heading.
- The file's location is `config.x.league_listings_path`: `../my-docs/league_listings.txt` in development (the
  checkout next to this one), `test/fixtures/files/league_listings.txt` in test, and in production the
  `LEAGUE_LISTINGS_PATH` env var, defaulting to Capistrano's shared directory (`../../shared/league_listings.txt` from
  `releases/<timestamp>/`, which is `/home/ptfghost/apps/protourfantasygolf.com/shared/league_listings.txt` on the
  server; legacy's default was `../../../league_listings.txt`). A missing file would show an empty table, so it has to be put
  there by hand, and `deploy.rb` stops the deploy (`deploy:check:league_listings`) if it isn't there. Under Passenger an env var has to be set with `passenger_env_var` in the site config.
- Names sort as plain case-sensitive strings, as legacy's did ("BIG BOYS LEAGUE" before "Bottom Feeders").
- No fragment caching, unlike legacy's `cache(controller, action)`: the page is ~70 parsed lines, and a cache keyed
  only on the action served stale rows until someone cleared it whenever the file was edited.
- Differences from legacy: a missing or unreadable file shows an empty table and logs a warning; legacy printed to stdout, and on a read error called `exit`, killing
  the server. A line that doesn't parse (wrong field count, bad date) is skipped and logged instead of raising.

Open Leagues (`/open_leagues`, `OpenLeaguesController`): the leagues whose line says `true` for accepting new players,
except any whose prize pool last season was $0, with the entry fee and last season's teams, prizes and prize pool. It reuses the Leagues page's search, sort choices (as `?sort=`) and
styles. It is **deliberately unlisted** -- not in the nav, `sitemap.xml` or `robots.txt`, and marked `noindex` -- so
don't add links to it. The Leagues page does not show these fields.

Phase 3 (Contact Us) complete: `ContactUsForm` (plain-Ruby form object, legacy's `EmailMsg` with the same method
names), `GoogleRecaptchaVerifier` (service object around the siteverify call; its HTTP is an injectable "poster" so
tests never reach Google, and it fails closed -- a missing token or secret, network error, non-200 or bad JSON all log
and return false), `ContactUsMailer#contact_message` (named that, not legacy's `message`, which collides with
`ActionMailer::Base#message`), `ContactUsController` (`new`/`create`/`thank_you`), and `recaptcha_controller.js`.
`test_helper.rb` gained `stub_class_method` (Minitest 6 has no `stub`) and `capture_log`. Notes:
- **Needs a secret before the live send works in production**: `recaptcha.secret_key` in encrypted credentials
  (`bin/rails credentials:edit`; the value is in legacy's `ApplicationController#verify_google_recaptcha`). Until
  then every verification fails and the form says "Unexpected error". The site key is public and sits in
  `config/environments/production.rb`; development and test use **Google's published always-pass test keys**
  (the widget says "for testing purposes only"), so the whole flow -- real widget, real siteverify call, real mailer --
  runs locally without the real secret. Production's `ActionMailer` also needs `postmark.server_token`.
- The reCAPTCHA widget is rendered explicitly by the Stimulus controller, not by Google's auto-render, which only
  fires when its script first executes -- under Turbo Drive that wouldn't be on this page. The page sets
  `turbo-cache-control: no-cache` so a snapshot with a rendered widget is never replayed into itself. The form is a
  normal Turbo form (the 422 re-render works; `data-turbo-submits-with` stops a double submit), unlike storks-now-
  rails8's, which forces a full page reload and a native submit instead. Verified in a browser, including arriving by
  Turbo visit from another page.
- The mail is plain text (legacy sent HTML, which collapsed the visitor's line breaks), To the commissioner, From the
  system address, Reply-To the visitor, with Postmark's stream/tag headers.
- Hardening beyond legacy: the honeypot field is checked first, so a bot learns nothing from validation messages;
  a subject is squished to one line, so a hand-crafted POST can't inject headers; the from address is matched with
  `\A...\z` (legacy's `^...$` accepted "valid@x.com\nBcc: ..."); a POST with no form fields gets the normal "enter all
  fields" message, not a 400; Google being unreachable shows the "Unexpected error" message, not a 500. The error text
  fixes legacy's "via by sending".

Phase 4 (Order Now) complete, at legacy's paths (`/order_now`, `POST /order_now`, `/order_now/thank_you`; legacy's
`/order_now/new` and a GET of `/order_now/place_order` redirect to the form). Linked from the nav as "New League
Request" (legacy had that link commented out whenever it didn't want more leagues, since total leagues must stay at
120 or less; to hide it again, delete the one line in `layouts/_nav_bar.html.erb`). `Order` (plain-Ruby form object, legacy's
`OrderNowController::Order` with the same method names but keyword arguments), `OrderNowController`
(`new`/`create`/`thank_you`), `OrderMailer#order_confirmation` (legacy's `order`), views under `order_now/` with a
`_field` partial, `order_now.css`. It reuses Phase 3's `GoogleRecaptchaVerifier`, `recaptcha_controller.js` and the
`ct*` form/thank-you styles (`.ctForm` now styles `.form-select` too). Notes:
- Same validation order and wording as legacy: required fields, email, password with a space, missing reCAPTCHA
  token, failed verification. Only heard_about_us, your_name and your_email are required.
- The mail is the same HTML as legacy (To the requester, BCC and Reply-To the commissioner, Postmark tag
  "New League Request", PayPal/Venmo/check instructions). Additional comments keep their line breaks (escaped first,
  then `simple_format`); legacy's HTML collapsed them.
- Differences from legacy: no `SanitizeHelper` (ERB escapes everything on output, and the one-line fields are
  squished so a hand-crafted POST can't put extra lines in the mail); the email is matched with `\A...\z`; the
  thank-you page redirects home when reloaded or visited directly (legacy rendered the home page at that URL); the
  flash says "has been submitted" (legacy: "been submitted"); the failed-reCAPTCHA message links to Contact Us; the
  intro's "For 2026, ..." notice is still hard-coded text, as in legacy, so update it each season.
- Needs the same production secrets as Contact Us (`recaptcha.secret_key`, `postmark.server_token`).

Phase 5 (deployment): **Capistrano + Passenger**, in use (`Capfile`, `config/deploy.rb`,
`config/deploy/production.rb`; Capistrano 3.20.1, whose version is pinned in the Gemfile and must match the `lock`
line in `deploy.rb`). The Kamal/Docker scaffold (Dockerfile, `.kamal/`, `bin/kamal`, `bin/thrust`, ...) was removed, and
the `kamal`/`thruster` Gemfile entries are commented out. It targets the **new cPanel server for the Rails 8 apps**
(68.183.164.91, as `ptfghost`; not legacy's VPS), always by IP address rather than hostname, so a DNS change can never
send a deploy to the wrong machine, deploying to
`/home/ptfghost/apps/protourfantasygolf.com`. The site is live at `www.protourfantasygolf.com`. Same server
quirks as storks-now-rails8, which was deployed first:
- **Passenger is configured by hand, not through cPanel's Application Manager**, which lists no apps for this account
  (`uapi PassengerApps list_applications` is empty, though storks-now runs). Each app is an Apache include file, edited
  as root, in `/etc/apache2/conf.d/userdata/std/2_4/ptfghost/<hostname>/*-passenger.conf` and the same file under
  `ssl/2_4/...`, setting `PassengerAppRoot` (`.../current`), `PassengerAppEnv`, `PassengerAppGroupName` and
  `PassengerRuby`. `PassengerRuby` must be `/usr/local/bin/ruby3.4`: the hostname's file once said `ruby3.3` (left from
  the legacy copy it first served), and Passenger then used the system Ruby and failed with "Could not find
  rails-8.1.4" and `/usr/share/gems/gems/bundler-...` in the trace -- only in Apache's `/var/log/apache2/error_log`,
  under the 500 page's Error ID, since `production.log` stays empty when Rails never boots. After editing:
  `/scripts/rebuildhttpdconf && httpd -t && /scripts/restartsrv_httpd`.
- No RVM: Ruby 3.4.13 is in `/opt/rubies`, and `deploy.rb` puts it first on the PATH (`default_env`); `capistrano-rvm`
  was dropped.
- cPanel mounts `/tmp` noexec, so `tmp_dir` is `/home/ptfghost/tmp` (for Capistrano's git SSH wrapper script).
- `ed25519` and `bcrypt_pbkdf` are listed in the Gemfile: Net::SSH needs them for an ed25519 key, and they only came
  with the `kamal` gem.
- `Gemfile.lock`'s `BUNDLED WITH` must equal Ruby 3.4.13's bundled Bundler (2.6.9). A different one makes Bundler
  auto-switch and re-exec through the system Ruby's shebang under Passenger ("Could not find rails-8.1.4"). Update with
  `bundle update --bundler=2.6.9`.
- Production logs to `log/production.log` (rotated, 10 MB x 5), since under Passenger STDOUT lands in Apache's
  error_log and shared/log would stay empty; the byte count is plain because `10.megabytes` isn't loaded yet in
  `config/environments/production.rb`.
- Postmark uses port 2525: 587 failed TLS verification (hostname mismatch) from the server.
Rails 8 specifics: `capistrano/rails/assets` precompiles Propshaft's assets, there is no
`capistrano/rails/migrations` since there is no database, and `config/master.key` is a linked file the deploy requires
to already exist in `shared/config/` on the server. Needed on the server (one time): `master.key`, the league listings
file, and the Passenger include file above.

Conventions worth knowing before porting a page:
- Legacy's Bootstrap 3 markup converts mechanically: `col-sm-*` -> `col-md-*` (Bootstrap 5's `sm` is 576px, its
  `md` 768px is what matched Bootstrap 3's `sm`), `hidden-xs` -> `d-none d-md-block`, `panel` -> `card`,
  `data-toggle` -> `data-bs-toggle`, Glyphicons -> Bootstrap Icons.
- Legacy CSS class names (`hmHero-*`, `gfCard-*`, `ssCard-*`, `lgTable*`, `prPrice*`, `faqItem-*`, `ct*`) are kept
  so views port mechanically; the styles are split into one file per concern under `app/assets/stylesheets/`.
- Views set their heading/title with `content_for(:page_heading)` / `content_for(:title)` (the layout renders
  them), not legacy's `page_title` helper.
- Legacy dead code is not ported: the `delivery_areas` helper, `get_yield_style`, `home/commishs_corner.rhtml`
  (unrouted), the unused datepicker/magnific-popup plugins, and the `hash.rb`/`string.rb`/`sanitize_patch.rb`
  Rails 2 shims.
- `CurrentSeason.year` replaces legacy's boot-time `CURRENT_SEASON` constant (which went stale in a long-running
  server after the Nov 1 rollover).
- `ApplicationController` deliberately has no `allow_browser` check, same as storks-now-rails8.
- `page_title_tag` builds the title with `safe_join`: `content_for` returns an already-escaped SafeBuffer, and plain
  string interpolation made the layout escape it twice ("Commissioner&#39;s Corner" in the browser tab).
- To compare a page against legacy, run `pro-tour-v2.0` on a spare port (`ruby script/server -p 3055`) next to this
  app on 3002; `preview_start` looks up launch configs from the session's original directory, so start both from
  the shell instead.

## Local setup

No database, no setup beyond `bundle install`. Secrets (the Postmark server token and the reCAPTCHA secret key) go in
encrypted credentials (`bin/rails credentials:edit`), not plaintext config -- unlike legacy, which has them as plain
constants. The values are in legacy's `config/environments/production.rb` and
`ApplicationController#verify_google_recaptcha`. Neither is needed in development or test (see Phase 3 above).

## Production checklist

Things that work locally but won't in production until someone does them (development and test use Google's always-pass
reCAPTCHA test keys and a captured-mail delivery method, so none of this shows up as a failure on a dev machine):

- [x] **`recaptcha.secret_key`** in encrypted credentials (`bin/rails credentials:edit`). Done: set to legacy's value
  and accepted by Google (checked 2026-10-09). Without it every Contact Us and Order Now submission ends in
  "Unexpected error".
- [x] **`postmark.server_token`** in encrypted credentials. Done: set to legacy's `POSTMARK_SERVER_TOKEN` (checked
  2026-10-09). Without it production can't send mail.
- [x] **`config/master.key`** is gitignored. Done: backed up off this machine (confirmed 2026-11-03), with a copy at
  `/home/ptfghost/apps/protourfantasygolf.com/shared/config/master.key` on the server (Capistrano links it into every
  release and stops the deploy if it's missing). Without it the encrypted credentials are unreadable.
- [x] **The league listings file**: the converted (8-field) `league_listings.txt` goes at
  `/home/ptfghost/apps/protourfantasygolf.com/shared/league_listings.txt` (the production default; the deploy stops if
  it's missing), or set `LEAGUE_LISTINGS_PATH` with `passenger_env_var`.
- [x] **Passenger serves the real domain** from the new server (`www.protourfantasygolf.com`, checked 2026-11-27).
  Include files are edited by hand, not through Application Manager.
- [x] **`config.hosts`** in `config/environments/production.rb`: `protourfantasygolf.com` and
  `www.protourfantasygolf.com`, with `/up` exempt. Anything else, such as the bare IP address, gets a 403. The test
  hostname used before launch was removed on 2026-11-27.
- [ ] **Bare-domain DNS**: on 2026-11-27 `protourfantasygolf.com` still resolved to 173.232.10.18, which redirects to
  `www` (`www` already points to the new server). The new server answers for the bare domain over HTTPS with a
  certificate covering both names.
- [ ] **`force_ssl`/`assume_ssl`** are still commented out. If `force_ssl` is turned on, set
  `config.ssl_options = { hsts: { subdomains: false } }`: Rails' default HSTS covers subdomains, and sent from the bare
  domain that would force HTTPS on every league subdomain.
- [x] Legacy `pro-tour-v2.0` stayed live and untouched until cutover.

To see which credentials are set (prints only true/false, never a value):

```bash
RAILS_ENV=production bin/rails runner 'puts({ recaptcha_secret_key: Rails.application.credentials.dig(:recaptcha, :secret_key).present?, postmark_server_token: Rails.application.credentials.dig(:postmark, :server_token).present? }.inspect)'
```

## Commands

```bash
# This machine's default Ruby (via rbenv) predates Rails 8 -- everything in this repo needs 3.4.13, which
# .ruby-version already pins; RBENV_VERSION= only matters if running commands from outside the repo dir.
bin/rails server          # dev server on 3002, Puma's default (legacy owns 3000, fantasy-golf-rails8 3001, storks-now-rails8 3003)
bin/rails test
bin/rails console
```

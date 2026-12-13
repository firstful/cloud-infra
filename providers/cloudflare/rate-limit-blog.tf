# Blog API rate limiting — ffilt.us zone (http_ratelimit phase).
#
# The public dashboard (blog.ffilt.us / ffilt.us) is served from Azure SWA;
# its /api/* Functions proxy to the homelab through Cloudflare Access.
# Until now there was no explicit limiter on that surface: only caching
# (Cache-Control max-age=300 on /api/* in staticwebapp.config.json, 15-60min
# in-Function caches). A scripted client could invoke the SWA Functions
# unbounded. This ruleset caps per-IP /api/ requests at the Cloudflare edge.
#
# Legit traffic: one page view makes <=3 API calls, then caches for 5-15
# minutes, so 100 req / 10 s per IP is ~300x headroom and only catches scripts.
#
# COVERAGE GAP (known, accepted for this change): zone rulesets only see
# traffic arriving via the proxied ffilt.us hostnames. The SWA origin
# hostnames (*.azurestaticapps.net, incl. staging) bypass Cloudflare
# entirely, so direct-to-origin abuse is not throttled by this ruleset.
# Those origins still serve only redacted counts, and the Function caches
# shield the homelab upstreams.

resource "cloudflare_ruleset" "blog_api_ratelimit" {
  zone_id     = var.zone_id_ffilt_us
  name        = "blog-api-ratelimit"
  kind        = "zone"
  phase       = "http_ratelimit"
  description = "Throttle /api/* on the public blog hosts (ffilt.us zone)"

  rules {
    action      = "block"
    description = "blog /api/ per-IP limit"
    expression  = "(http.host eq \"blog.ffilt.us\" or http.host eq \"ffilt.us\") and starts_with(http.request.uri.path, \"/api/\")"
    ratelimit {
      # cf.colo.id is required: rate-limit counting runs at colo level (CF error 20155)
      characteristics     = ["cf.colo.id", "ip.src"]
      period              = 10
      requests_per_period = 100
      mitigation_timeout  = 10
    }
  }
}

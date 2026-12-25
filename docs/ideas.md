# Ideas for later

Things worth doing someday, with what is already known about them.

## Readable service names instead of IP and port

**Status:** postponed until the server moves to a mini PC (noted 2026-12-25).

**Goal:** open services at addresses like `http://navidrome.<domain>`, without a port, both at home
and away. At home it should work with Tailscale off. For now the services are opened by IP and port,
see [tailscale.md](tailscale.md).

### Why not on the phone

An address without a port means port 80 (HTTP) or 443 (HTTPS). Android normally doesn't let apps
use ports below 1024 without root. DNS can't help: an ordinary record holds an address, not a port.

### Plan for the mini PC

1. Run a reverse proxy, such as Caddy, on ports 80 and 443. It picks the service by name:
   `navidrome.<domain>` goes to port 4533, `grocy.<domain>` to 9283, and so on.
2. Point `*.<domain>` at the mini PC's LAN address, in one of two ways:
   - **Public DNS:** a purchased domain, or a free DuckDNS name. Needs no DNS server at home, but the
     LAN address is visible in public DNS, and names don't resolve while the internet is down.
     The current router passes such answers through (checked 2026-12-25).
   - **DNS server at home:** AdGuard Home on port 53, set as the DNS server in the router. Works
     without internet, but Tailscale also has to be told to use it for `<domain>` away from home.
3. Advertise the mini PC's address as a Tailscale subnet route, as in [tailscale.md](tailscale.md).
4. Optional: HTTPS. With a public domain, Caddy can get certificates through a DNS challenge, without
   opening the server to the internet. This needs a Caddy build with the DNS provider's plugin.

Home Assistant will probably need the proxy listed in `trusted_proxies`.

### Options that would work on the phone

| Option | Drawback |
|---|---|
| Caddy on one shared port: `http://navidrome.<domain>:8888` | The port stays in the address |
| Redirect rules in Cloudflare to `http://home.<domain>:4533` | Needs a purchased domain, the port shows after the redirect, and apps may not follow it |
| Tailscale Services: `https://navidrome.<tailnet>.ts.net` | Tailscale must be on at home too, and the server needs a tag instead of a user account. Not tested without root |

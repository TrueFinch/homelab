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

## Single sign-on for all services

**Status:** postponed (noted 2026-12-25), too much machinery for the current number of services.
Worth revisiting when there are more services or users, or after the move to a mini PC: it shares the
reverse proxy, names and HTTPS with [readable service names](#readable-service-names-instead-of-ip-and-port).

**Goal:** sign in to Grocy, Navidrome and future services with one set of credentials
instead of creating users in each of them.

### What the services support

| Service | Single sign-on |
|---|---|
| Grocy 4.8.1 | Yes: `ReverseProxyAuthMiddleware` (username in a header) or LDAP. Unknown users are created automatically; API keys keep working. |
| Navidrome | Yes in the browser: [`ExtAuth.TrustedSources` and `ExtAuth.UserHeader`](https://navidrome.org/docs/usage/integration/authentication/). No LDAP or native OIDC found. Subsonic apps would keep using a Navidrome password. |
| Home Assistant | [Not built in](https://www.home-assistant.io/docs/authentication/providers/), only through third-party components. |

Grocy matches existing users by username, so using the same username everywhere now makes a later move easier.

### Options

1. **Free DNS name + Authelia + Caddy (preferred).** A free name, for example from
   [deSEC](https://desec.readthedocs.io/en/latest/integrations/lets-encrypt.html), points to the server's
   LAN address (away from home: [tailscale.md](tailscale.md)), and the certificate is issued through DNS-01 with no ports open to the internet.
   Works on any device at home. Costs: two more services and certificate renewal to look after, and
   on the phone, a port in every URL, because Android without root can't bind 443.
2. **Tailscale Serve identity headers.** [Tailscale Serve](https://tailscale.com/docs/features/tailscale-serve)
   provides HTTPS and passes the user's Tailscale login to the service, so there is no login page.
   Least setup, but every device needs Tailscale, every person needs an account, and it doesn't cover
   services that need an OIDC provider.

Ruled out: LDAP (no Navidrome support) and a private CA (has to be installed on every device).

### Keep in mind

- [Authelia](https://www.authelia.com/configuration/session/introduction/) requires HTTPS and a real
  hostname; it doesn't work with a bare IP address.
- With header authentication, services must be reachable only through the proxy, and the proxy must
  overwrite the username header. Otherwise anyone on the network can sign in as any user.
- The proxy has to let API clients through without the login page: Grocy `/api`, Navidrome `/rest`.
- If the login service is down, none of the connected services open in the browser.

### Not tested

- Authelia on the phone (arm64 musl builds exist).
- Issuing and renewing the certificate there.
- Tailscale Serve with userspace networking.

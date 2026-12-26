# Coolify staging behind Cloudflare Tunnel

Use a hostname already covered by the operator's tunnel. Cloudflare terminates
client HTTPS and forwards requests through the tunnel to Traefik over HTTPS.
The hostname and health check are public. Cloudflare can see requests and responses.
Keep real documents out of staging until the privacy and backup checks are complete.

```text
Client --> Cloudflare --> Traefik --> gateway --> relay --> SQLite
```

## Configuration

1. Select the reviewed Git commit and raw Compose with `/compose.coolify.yaml`.
   Leave generated domains and port mappings empty. Disable automatic deployments.
2. Confirm that Traefik uses the external `coolify` network, the `https`
   entrypoint and the `letsencrypt` resolver. Use a unique router name per stack.
3. Set runtime variables in Coolify. Keep secrets out of build arguments and logs.

| Variable | Value |
| --- | --- |
| `PAPERBOARD_HOSTNAME` | Tunnel hostname without scheme |
| `PAPERBOARD_PUBLIC_BASE_URL` | HTTPS origin at the same hostname |
| `PAPERBOARD_MASTER_KEY` | 32 random bytes encoded as base64 |
| `PAPERBOARD_ADMIN_TOKEN` | Separate high-entropy secret |

The gateway checks bearer token format. The relay verifies each token and scope.
Only the gateway joins the proxy network. The relay uses an internal Docker network.
Admin listens on loopback inside the relay. No Tailscale key is needed.
External providers, web reading and remote tablet control are outside this profile.

## Verification and rollback

- Run `just check` before deploying. Check both container health checks.
- Request `/healthz` over HTTPS. Expect a relay response without `admin-local`.
- Check that the status endpoint requires authentication and admin paths return 404.
- Provision device and client credentials separately through relay loopback.
  Grant only required scopes. Keep the admin token off client devices.
- Test delivery using synthetic data. Verify that assets have private cache headers.
- To withdraw the route, stop the staging application. Keep the data volume.
  Back up the stopped volume and store the master key separately before any migration.
  Restore a matching data snapshot and commit together. Test recovery in isolation.

# Private Paperboard relay on Coolify

This is a staging plan. The Compose file has passed local configuration checks.
A container build, a Coolify deployment and a tablet round trip are still pending.

```text
Client or tablet --> Tailscale HTTPS --> relay on loopback --> SQLite and assets
```

## Scope

Use one relay replica with its own data volume. The Tailscale container shares
its network namespace with the relay. Only the relay API goes through Serve.
The administration API stays on loopback inside the namespace.
This configuration has no public domain, host ports, SSH key or remote control bridge.
Any workflow that requires the bridge, including launching an app remotely,
needs a separate design. Start by opening Paperboard on the tablet manually.

## Staging configuration

1. Create a [Git Compose application](https://coolify.io/docs/applications/builds/docker-compose)
   from a reviewed commit. Use the repository root and `/compose.coolify.yaml`.
2. Leave domains empty. Disable automatic deployment for the first test.
   Use raw Compose if the platform would otherwise inject networks or proxy labels.
   Inspect the rendered resource before deployment. The relay must keep
   `network_mode: service:tailscale` with no extra networks or published ports.
3. Enable HTTPS certificates on the tailnet. Limit inbound access to approved
   identities on port 443. Use a dedicated device name and a scoped enrollment key.
4. Set these runtime variables in Coolify. Keep secrets out of build arguments and logs.

| Variable | Value |
| --- | --- |
| `PAPERBOARD_TS_HOSTNAME` | Unique node name, defaults to `paperboard` |
| `PAPERBOARD_TS_AUTHKEY` | Tailscale enrollment key for this service |
| `PAPERBOARD_PUBLIC_BASE_URL` | Private HTTPS origin of that node |
| `PAPERBOARD_MASTER_KEY` | 32 random bytes encoded as base64 |
| `PAPERBOARD_ADMIN_TOKEN` | Separate high-entropy secret |

## Checks and recovery

- Run `scripts/test-coolify.sh` to validate the rendered configuration offline.
- Verify both container health checks. From an approved client, check
  `/healthz` over private HTTPS. Expect the relay response without `admin-local`.
- Verify that an unapproved client cannot connect. Check that no host port is published.
- Provision separate device and client credentials through loopback.
  Grant only the required scopes. Keep admin credentials off the tablet.
- Use a synthetic card. Verify receipt, then restart the staging stack and check
  that the card and Tailscale identity survive. Repeat after a sidecar recreation.
- Stop the stack before copying both volumes for a consistent backup.
  Store the master key separately. Test recovery in isolation with fresh network credentials.
  Never start two copies of the same Tailscale identity.
- To roll back, stop the stack and restore the previous commit and its matching data snapshot.
  Revoke the node if retiring the deployment. Keep the volumes until recovery is verified.

#!/usr/bin/env bash
set -Eeuo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
command -v docker >/dev/null || { echo "Install Docker Compose v2 or later." >&2; exit 1; }
command -v node >/dev/null || { echo "Install Node.js 24 or later." >&2; exit 1; }

# Render with placeholders so the test never needs deployment credentials.
export PAPERBOARD_TS_AUTHKEY=placeholder PAPERBOARD_ADMIN_TOKEN=placeholder
export PAPERBOARD_PUBLIC_BASE_URL=https://paperboard.invalid PAPERBOARD_MASTER_KEY=placeholder
docker compose --env-file /dev/null -f compose.coolify.yaml config --format json | node --input-type=module -e '
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
const { services } = JSON.parse(readFileSync(0, "utf8"));
assert.deepEqual(Object.keys(services).sort(), ["relay", "tailscale"]);
for (const service of Object.values(services)) {
    assert.equal(service.ports?.length ?? 0, 0);
    assert.ok(service.healthcheck?.test);
}
assert.equal(services.relay.network_mode, "service:tailscale");
const config = services.relay.environment;
assert.equal(config.PAPERBOARD_HOST, "127.0.0.1");
assert.equal(config.PAPERBOARD_ADMIN_HOST, "127.0.0.1");
assert.notEqual(config.PAPERBOARD_PORT, config.PAPERBOARD_ADMIN_PORT);
assert.ok(services.relay.volumes.some(v => v.type === "volume" && v.target === config.PAPERBOARD_DATA_DIR));
const serve = JSON.parse(readFileSync("deploy/coolify/serve.json", "utf8"));
assert.deepEqual(serve, {
    TCP: {443: {HTTPS: true}},
    Web: {"${TS_CERT_DOMAIN}:443": {Handlers: {"/": {Proxy: "http://127.0.0.1:" + config.PAPERBOARD_PORT}}}}
});
console.log("Compose and private relay routing checks passed.");
'

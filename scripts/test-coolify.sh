#!/usr/bin/env bash
set -Eeuo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
command -v docker >/dev/null || { echo "Install Docker Compose v2 or later." >&2; exit 1; }
command -v node >/dev/null || { echo "Install Node.js 24 or later." >&2; exit 1; }

# Render with placeholders so the test never needs deployment credentials.
export PAPERBOARD_HOSTNAME=paperboard.invalid PAPERBOARD_ADMIN_TOKEN=placeholder
export PAPERBOARD_PUBLIC_BASE_URL=https://paperboard.invalid PAPERBOARD_MASTER_KEY=placeholder
docker compose --env-file /dev/null -f compose.coolify.yaml config --format json | node --input-type=module -e '
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
const { services } = JSON.parse(readFileSync(0, "utf8"));
assert.deepEqual(Object.keys(services).sort(), ["gateway", "relay"]);
for (const service of Object.values(services)) {
    assert.equal(service.ports?.length ?? 0, 0);
    assert.ok(service.healthcheck?.test);
}
assert.deepEqual(Object.keys(services.relay.networks), ["backend"]);
assert.equal(services.relay.labels["traefik.enable"], "false");
assert.equal(services.gateway.labels["traefik.http.routers.paperboard-staging.entrypoints"], "https");
assert.equal(services.gateway.labels["traefik.http.services.paperboard-staging.loadbalancer.server.port"], "8080");
assert.equal(services.gateway.environment, undefined);
const config = services.relay.environment;
assert.equal(config.PAPERBOARD_ADMIN_HOST, "127.0.0.1");
assert.notEqual(config.PAPERBOARD_PORT, config.PAPERBOARD_ADMIN_PORT);
assert.ok(services.relay.volumes.some(v => v.type === "volume" && v.target === config.PAPERBOARD_DATA_DIR));
const gateway = readFileSync("deploy/coolify/nginx.conf", "utf8");
assert.ok(gateway.includes("http://relay:" + config.PAPERBOARD_PORT));
assert.ok(!gateway.includes(config.PAPERBOARD_ADMIN_PORT));
console.log("Compose and gateway routing checks passed.");
'

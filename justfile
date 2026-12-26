# Local fork checks. No tablet or running container engine required.
check:
    pnpm check
    pnpm test
    scripts/test-paperboard-ui.sh
    scripts/test-coolify.sh
    scripts/test-inkling.sh
    scripts/bootstrap-ssh.sh --dry-run
    bash -c 'set -eu; for script in scripts/*.sh scripts/remarkable deploy/tablet/*.sh; do bash -n "$script"; done'
    scripts/scan-repository.sh
    git diff --check HEAD

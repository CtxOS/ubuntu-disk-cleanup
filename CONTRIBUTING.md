# Contributing

Thanks for helping improve Free Disk Space (Ubuntu).

## Before opening a pull request

1. Keep cleanup operations narrowly scoped and document exactly what they remove.
2. New destructive cleanup options must default to `false` unless there is a strong compatibility reason otherwise.
3. Never interpolate `${{ inputs.* }}` directly into a shell script. Pass inputs through `env:` and validate them.
4. Never use `rm -rf` on an unvalidated variable or `swapoff -a`.
5. Add unit tests for helper logic and update the README input/output tables.
6. Run the checks below:

```bash
bash -n scripts/cleanup.sh scripts/lib/common.sh scripts/cleanup/*.sh
shellcheck scripts/cleanup.sh scripts/lib/common.sh scripts/cleanup/*.sh
shfmt -i 2 -d scripts/cleanup.sh scripts/lib/common.sh scripts/cleanup/*.sh
bats tests
```

Do not run destructive integration tests against a personal or production self-hosted runner. Use disposable VMs or GitHub-hosted runners.

## Pull request checklist

- [ ] The cleanup scope is documented.
- [ ] Destructive behavior is opt-in.
- [ ] Failure behavior is explicit and observable.
- [ ] Ubuntu compatibility has been considered.
- [ ] Tests and documentation are updated.

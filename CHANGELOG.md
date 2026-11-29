# Changelog

All notable changes to this project are documented here.

## Unreleased

- Split the composite action into small cleanup modules.
- Validate boolean inputs passed through environment variables.
- Measure available space on the root filesystem consistently.
- Add per-operation reporting, GitHub Step Summary, and action outputs.
- Add safer opt-in switches for package, Docker cache/volume, tool-cache, and swap cleanup.
- Add Bats tests and Ubuntu CI/integration workflows.

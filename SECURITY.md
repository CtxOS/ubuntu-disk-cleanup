# Security Policy

## Supported versions

Security fixes are applied to the latest major release. Users should update to the latest supported release tag.

## Reporting a vulnerability

Please do not report security vulnerabilities in public issues. Use GitHub's private vulnerability reporting feature for this repository, or contact the repository maintainers through a private channel.

## Security considerations

This action deletes system directories, removes APT packages, and can prune Docker resources. Use it primarily on disposable runners. Review each enabled input, especially `tool-cache`, `remove-unused-packages`, `docker-volumes`, and `swap-storage`, before using it on self-hosted infrastructure.

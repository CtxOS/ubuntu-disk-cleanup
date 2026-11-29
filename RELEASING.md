# Releasing

1. Merge the release changes into the default branch.
2. Update the release notes and verify CI is green on Ubuntu 22.04, 24.04, and 26.04.
3. Create and push a semantic version tag:

   ```bash
   git tag -a v1.0.0 -m "Release v1.0.0"
   git push origin v1.0.0
   ```

4. Publish a GitHub Release for the tag.
5. For users who consume a major-version reference, move the `v1` tag to the new release commit and push the update:

   ```bash
   git tag -f v1 v1.0.0
   git push origin v1 --force
   ```

   Protect release tags and restrict who can update them. Never move a version tag unexpectedly after publishing a release.

The action uses only repository-local scripts, so no separate build or packaging step is required.

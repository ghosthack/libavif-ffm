# Publishing to Maven Central

Publishing is gated by a non-prerelease GitHub Release. Pushes and pull
requests build and test but never publish.

## Release procedure

1. Set the same non-SNAPSHOT version in the parent and both module poms, and
   update versioned documentation.
2. Merge the release commit to `main` and wait for CI to pass.
3. Publish a GitHub Release tagged `v<version>` at that exact commit.
4. The release workflow rebuilds and tests all three native classifiers from
   the tag, combines them, signs the artifacts, and deploys to Maven Central.

Repository secrets required by the workflow are
`MAVEN_CENTRAL_USERNAME`, `MAVEN_CENTRAL_PASSWORD`, `GPG_PRIVATE_KEY`, and
`GPG_PASSPHRASE`.

Run `mvn -Prelease -Dgpg.skip=true clean verify` to check source, javadoc, and
artifact packaging locally without publishing. Maven releases are immutable;
publish changed content under a new version.

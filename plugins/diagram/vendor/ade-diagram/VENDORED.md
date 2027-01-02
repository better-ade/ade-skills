# Vendored: ade-diagram v0.3.0

From `ade-diagram-0.3.0.tgz` of https://github.com/better-ade/ade-diagram/releases/tag/v0.3.0, sha256
`d52760ac9626c7f55603593d732fc07f811e3e0a59688e8650205dc013efc65f`. MIT, see `LICENSE`.

Only the converter is here, unedited: `dist/*.js`, `package.json` and `LICENSE`. The drawing canvas (`dist/canvas`,
with its bundled maxGraph) is left out, so the `./canvas` exports in `package.json` point at nothing. The type files
and the README are left out too. `tests/diagram.sh` pins every file by sha256: to update, replace them from a newer
release and change the hashes there.

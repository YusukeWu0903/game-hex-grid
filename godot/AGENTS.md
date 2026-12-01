# Test build delivery

## Unattended Godot execution

- Use PowerShell 7 `tools/Invoke-GodotGuarded.ps1` for background checks, tests and exports, including `--check-only`. Set a bounded timeout and a D-drive evidence prefix. Do not invoke an unguarded engine process for these tasks.
- The helper records command, PID, timestamps, exit status, stdout and stderr; it suppresses inherited Windows fault dialogs and kills only its owned process tree on timeout. This is containment, not a fix for native engine crashes. Do not change global WER/registry settings.
- Check failed runs immediately; do not leave a crashed or timed-out session unattended. Preserve evidence and distinguish script errors from native crashes.

The user requested on 2026-11-28 that future test builds be uploaded directly to their Google Drive because local disk space is limited.

- Default destination: HexTactics 六角戰棋試玩版, folder ID `1Yy5cqjWYX0PjhhKYUbOaWFkCH7szpeXu`.
- Folder: https://drive.google.com/drive/folders/1Yy5cqjWYX0PjhhKYUbOaWFkCH7szpeXu
- Stage builds under `D:/Codex/visualizations/<date>/<task>/`, never on C drive. Include date and game commit in ZIP filenames; include launcher, README and license notices.
- Test the exported PCK, upload, verify folder/name/size, and read back the uploaded ZIP to compare SHA-256 before deleting local delivery copies.
- After verification, remove only that task's generated build directory, ZIP and download verification copy. Keep small receipts, hashes, logs and screenshots. Do not delete source, saves, authoring assets, unrelated previews or cloud versions.
- If upload or verification fails, retain the local package and report the unresolved step. Never claim a synced folder alone proves successful upload.
- Record release links and hashes in `docs/RELEASES.md` and the shared daily work log.

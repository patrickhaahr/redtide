# Recovery

## Sub-features

Automatic daily snapshots, manual backup, cold start, legacy upgrade, and recovery to a new file.

## How to get to it (user POV)

Open Settings and Server as ava. Use the backup control, observe the latest successful backup, then restart the test server.

## Driving it with Nushell

Verify a private daily snapshot is created automatically. Make progress and trigger a manual backup. Use the resulting daily file and a fresh destination.

```nu
let archive = (ls ($db + '.backups') | where name ends-with '.sqlite' | sort-by name | last | get name)
let recovered = ($work | path join recovered.sqlite)
^./out/redtide-server restore $recovered $archive
^sqlite3 -readonly $recovered 'pragma integrity_check; pragma foreign_key_check; select count(*) from progress'
```

Expect ok, no foreign key errors and the recorded progress. A repeated restore must refuse to overwrite the file. Start a test server from the recovered copy and reopen the same episode. Run `devenv shell -- blood test server/storage/` for migration, damaged schema, retention and interrupted-backup coverage.

## Gotchas

Restore to a new database. Never replace a live file or move SQLite sidecars independently. An uninitialized database must not start serving. Multi-user legacy upgrades need an explicit owner and original root.

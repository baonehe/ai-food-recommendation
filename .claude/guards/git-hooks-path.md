---
name: git-hooks-path
event: bash
action: block
pattern: git[[:space:]][^;&|]*(-c[[:space:]]*|--config-env[[:space:]=]+)[^[:space:]]*(core\.hooks[Pp]ath|[Ii]nclude\.[Pp]ath|[Ii]nclude[Ii]f\.)|GIT_CONFIG_(COUNT|PARAMETERS|KEY_[0-9]+)=
---
# git-hooks-path

This points git at a different hooks directory or config for one command, which skips the project's git hooks just as `--no-verify` does. Run the git command without the override, and fix what the hook reports. If the user asked for it in so many words, ask them to run it themselves with `! <command>`.

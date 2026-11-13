---
name: security
triggers: /api/ auth login password token permission package.json package-lock.json pnpm-lock.yaml .lock go.mod go.sum Cargo.toml requirements.txt pyproject.toml Pipfile Gemfile composer.json pom.xml build.gradle
content: authori[sz]|authent|permission|\.roles?([^a-z_]|$)|has_?role|is_?admin|\.owner|owner_?id|can_?(access|edit|delete|update|modify|manage|view|write)|access_?token|api_?key|secret|passw|jwt|csrf|session|bearer|forbidden|(^|[^0-9])403([^0-9]|$)|@app\.(route|get|post|put|delete|patch)|@router\.|router\.(get|post|put|delete|patch)\(|login_required|before_action|middleware|\(request[,)]|\(req, *res[,)]|\.(id|uid|user_?id|owner_?id)[[:space:]]*[!=]==?|(user|author|tenant)_?id
knowledge-refs: api/common/authentication.md api/common/authorization.md
---

# Security

## Blocking 🔴

- Is any user input concatenated into a query, command, path, or template?
- Is an authorization check missing on a route that changes or exposes data?
- Can one user reach another user's record by changing an id in the request?
- Is a secret, token, or password present in source, logs, or an error message?
- Is a JWT or other signed token accepted without checking its signature algorithm, expiry, issuer, and audience, or with `alg: none` allowed?
- Is a password stored or compared as plain text or with a fast hash such as MD5 or SHA-256, instead of a password hash such as bcrypt, scrypt, or argon2?
- Does an error response leak internals, such as a stack trace, a query, or a file path?
- Does the server fetch a URL the caller influenced (webhook, import-from-url, image proxy) without an allowlisted host and a check against private/reserved IPs?
- Is LLM/model output passed into `eval`, a query, a shell, or the DOM without being validated first?

## Should fix 🟡

- Is input validated at the boundary, or trusted because "the UI restricts it"?
- Are uploads restricted by type and size?
- Is anything sensitive cached or stored where it does not need to be?
- Does a new dependency install run scripts, or does an audit finding get dismissed without checking whether the vulnerable path is actually reachable?
- Does a dependency upgrade bundle multiple packages into one change instead of one per change, or land with no changelog/lockfile-diff review? "Just a version bump" is still a behavior change nobody read.

## Suggestion 🟢

- Would failing closed rather than open be safer here?

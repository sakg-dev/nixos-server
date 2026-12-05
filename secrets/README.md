**Create or Edit age encrypted file:**
- create a new entry in `agenic-rules.nix`
- run: `printf '&s\n' '<secret_val>' | nix run github:ryantm/agenix -- -e <secret_name>.age`

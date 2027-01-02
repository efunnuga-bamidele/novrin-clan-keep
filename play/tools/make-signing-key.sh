#!/bin/bash
# Makes the key that signs Novrin Clan Keep for Android and hands it to GitHub as a secret. Run once, by the owner of the app.
# Keep the file and the password safe: without them no update can ever be installed over the published app.
set -euo pipefail
REPO="efunnuga-bamidele/novrin-clan-keep"
FILE="$HOME/Novrin-keys/novrin-clan-keep.jks"
KEYTOOL=$(ls -d "$HOME"/Library/Java/jdk-17*/Contents/Home/bin/keytool 2>/dev/null | head -1 || true)
KEYTOOL=${KEYTOOL:-keytool}
gh auth status >/dev/null

if [ -e "$FILE" ]; then
  echo "The key exists already: $FILE. It is used again, not replaced."
  read -rsp "Its password: " CLANKEEP_PASS; echo
else
  read -rsp "Choose a password (at least 8 characters, nothing is shown): " CLANKEEP_PASS; echo
  read -rsp "The same password again: " AGAIN; echo
  [ "$CLANKEEP_PASS" = "$AGAIN" ] || { echo "The two are different. Nothing was made."; exit 1; }
  [ ${#CLANKEEP_PASS} -ge 8 ] || { echo "That is too short. Nothing was made."; exit 1; }
fi
export CLANKEEP_PASS
mkdir -p "$(dirname "$FILE")"; chmod 700 "$(dirname "$FILE")"
if [ ! -e "$FILE" ]; then
  "$KEYTOOL" -genkeypair -keystore "$FILE" -storetype PKCS12 -alias novrin-clan-keep -keyalg RSA -keysize 4096 \
    -validity 18250 -dname "CN=Novrin" -storepass:env CLANKEEP_PASS
  chmod 600 "$FILE"
fi
"$KEYTOOL" -list -keystore "$FILE" -alias novrin-clan-keep -storepass:env CLANKEEP_PASS >/dev/null || { echo "Wrong password."; exit 1; }
# Only a run on the main branch may read the two secrets
echo '{"deployment_branch_policy":{"protected_branches":false,"custom_branch_policies":true}}' | gh api -X PUT "repos/$REPO/environments/release" --input - >/dev/null
gh api "repos/$REPO/environments/release/deployment-branch-policies" --jq '.branch_policies[].name' | grep -qx main \
  || gh api -X POST "repos/$REPO/environments/release/deployment-branch-policies" -f name=main >/dev/null
base64 < "$FILE" | tr -d '\n' | gh secret set CLANKEEP_KEYSTORE_B64 --env release -R "$REPO"
printf %s "$CLANKEEP_PASS" | gh secret set CLANKEEP_KEYSTORE_PASSWORD --env release -R "$REPO"
echo
echo "Done. Put a copy of this file and its password somewhere safe: $FILE"

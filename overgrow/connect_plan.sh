#!/bin/bash
# Connects OverGrow HQ's coach to your own Claude plan (no API bill). Runs on the server, from Cloud Shell:
#   gcloud compute ssh swing --zone=us-central1-a -- -t "curl -fsSL https://raw.githubusercontent.com/walkernalley99-design/swing-updates/main/overgrow/connect_plan.sh -o /tmp/c.sh && bash /tmp/c.sh"
# It opens Claude's sign-in, you approve and paste the code, and the token is saved straight into OverGrow HQ.
LOG=$(mktemp)
echo ""
echo "Open the link Claude shows, sign in to your Claude account, then paste the code back here."
echo ""
script -qc "claude setup-token" "$LOG"
TOKEN=$(grep -ao 'sk-ant-oat01-[A-Za-z0-9_-]*' "$LOG" | tail -1)
rm -f "$LOG"
if [ -z "$TOKEN" ]; then echo "No token came back. Run this again."; exit 1; fi
TOKEN="$TOKEN" python3 - <<'PY'
import json, os
p = os.path.expanduser("~/overgrow/config.json")
c = json.load(open(p))
c["claude_oauth_token"] = os.environ["TOKEN"]
json.dump(c, open(p, "w"), indent=2)
PY
sudo systemctl restart overgrow
echo ""
echo "Done. The OverGrow coach now runs on your Claude plan."

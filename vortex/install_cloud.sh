#!/bin/bash
# Vortex: one-time setup on your cloud server (the same Google Cloud server Swing runs on).
# In Google Cloud Shell (shell.cloud.google.com), paste:
#   gcloud compute ssh swing --zone=us-central1-a -- "curl -fsSL https://raw.githubusercontent.com/walkernalley99-design/swing-updates/main/vortex/install_cloud.sh | bash"
# Vortex then runs 24/7 on port 8777, restarts after reboots, and installs updates from GitHub by itself.
set -e
FEED="https://raw.githubusercontent.com/walkernalley99-design/swing-updates/main/vortex/latest.json"
DIR="$HOME/vortex"
PORT=8777

echo "Installing Vortex (2-4 minutes)..."
sudo apt-get update -qq
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq python3 python3-venv python3-pip curl unzip >/dev/null

# Small free servers have 1 GB of memory (shared with Swing): make sure there's swap
if [ "$(free -m | awk '/Mem:/{print $2}')" -lt 2000 ] && ! swapon --show | grep -q swapfile; then
  sudo fallocate -l 2G /swapfile && sudo chmod 600 /swapfile && sudo mkswap /swapfile >/dev/null && sudo swapon /swapfile
  grep -q '/swapfile' /etc/fstab || echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab >/dev/null
fi

mkdir -p "$DIR"
cd "$DIR"
echo "Downloading the newest Vortex from GitHub..."
FEED="$FEED" python3 - << 'PY'
import hashlib, io, json, os, re, urllib.request, zipfile
info = json.load(urllib.request.urlopen(os.environ["FEED"], timeout=30))
blob = urllib.request.urlopen(info["zip"], timeout=120).read()
if hashlib.sha256(blob).hexdigest() != info["sha256"].lower():
    raise SystemExit("The download was damaged. Run the command again.")
z = zipfile.ZipFile(io.BytesIO(blob))
never = {"config.json", "state.json", "wallet.json", "status.json"}
n = 0
for f in z.infolist():
    name = re.sub(r"^[^/]*vortex[^/]*/", "", f.filename, flags=re.I)
    if f.is_dir() or ".." in name or os.path.basename(name) in never:
        continue
    os.makedirs(os.path.dirname(name) or ".", exist_ok=True)
    open(name, "wb").write(z.read(f)); n += 1
print("Vortex %s: %d files" % (info["version"], n))
PY

echo "Installing Python packages..."
[ -d .venv ] || python3 -m venv .venv
.venv/bin/pip install -q --upgrade pip >/dev/null
.venv/bin/pip install -q -r requirements.txt

# Pretend money to start, phone access on (the link has a secret key)
[ -f config.json ] || echo '{"mode": "paper", "phone_access": true, "paper_starting_usd": 25}' > config.json

# Tailscale: the private link between this server and your phone. Swing's setup usually did this already.
if ! command -v tailscale >/dev/null 2>&1; then
  curl -fsSL https://tailscale.com/install.sh | sh
fi
if ! tailscale ip -4 >/dev/null 2>&1; then
  echo ""
  echo "Open the link below and sign in with the SAME account you use in the Tailscale app on your iPhone:"
  sudo tailscale up --hostname=swing-cloud
fi
TSIP=$(tailscale ip -4 | head -1)

RUNAS="$(id -un)"
sudo tee /etc/systemd/system/vortex.service >/dev/null << UNIT
[Unit]
Description=Vortex meme coin bot
After=network-online.target tailscaled.service
Wants=network-online.target

[Service]
User=$RUNAS
WorkingDirectory=$DIR
ExecStart=$DIR/.venv/bin/python $DIR/app.py
Restart=always
RestartSec=5
Environment=PYTHONUNBUFFERED=1
Environment=VORTEX_SERVICE=1
Environment=PORT=$PORT

[Install]
WantedBy=multi-user.target
UNIT
sudo systemctl daemon-reload
sudo systemctl enable vortex >/dev/null 2>&1
sudo systemctl restart vortex
sleep 8

KEY=$(python3 -c "import json;print(json.load(open('$DIR/config.json')).get('access_key',''))" 2>/dev/null || true)
echo ""
if systemctl is-active --quiet vortex; then
  echo "Done. Vortex runs 24/7 on this server, next to Swing, and updates itself from GitHub."
else
  echo "Vortex didn't start. Run:  sudo journalctl -u vortex -n 50   and send the output to Claude."
fi
echo ""
echo "Your Vortex link (Tailscale on):  http://$TSIP:$PORT/?key=$KEY"
echo "Open it in Safari on your iPhone, then Share -> Add to Home Screen."
echo "On your PC: Vortex -> Profile -> Use my cloud Vortex -> paste the same link, so only the cloud trades."

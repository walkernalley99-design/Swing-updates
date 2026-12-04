#!/bin/bash
# One command, run in Google Cloud Shell: makes the free cloud server (if missing) and installs OverGrow HQ on it.
#   curl -fsSL https://raw.githubusercontent.com/walkernalley99-design/swing-updates/main/overgrow/setup_server.sh | bash
# The server is named "swing" so Swing and Vortex can be installed on it later too.
set -e
PROJECT="${PROJECT:-lead-machine-507616}"
ZONE=us-central1-a
gcloud config set project "$PROJECT" >/dev/null 2>&1

echo "1/4 Turning on billing for the project (free server stays \$0)..."
if [ "$(gcloud billing projects describe "$PROJECT" --format='value(billingEnabled)')" != "True" ]; then
  BA=$(gcloud billing accounts list --filter=open=true --format='value(name)' | head -1)
  [ -z "$BA" ] && { echo "No open billing account found. Finish billing setup first."; exit 1; }
  gcloud billing projects link "$PROJECT" --billing-account="$BA" >/dev/null
fi

echo "2/4 Turning on Compute Engine (1-2 minutes the first time)..."
gcloud services enable compute.googleapis.com

echo "3/4 Making the free server..."
if ! gcloud compute instances describe swing --zone=$ZONE >/dev/null 2>&1; then
  # e2-micro + 30 GB standard disk in us-central1 is in Google's always-free tier.
  gcloud compute instances create swing --zone=$ZONE --machine-type=e2-micro \
    --image-family=debian-12 --image-project=debian-cloud \
    --boot-disk-size=30GB --boot-disk-type=pd-standard --quiet
  echo "Waiting for it to boot..."
  sleep 45
fi

echo "4/4 Installing OverGrow HQ on it..."
for i in 1 2 3; do
  gcloud compute ssh swing --zone=$ZONE --quiet -- \
    "curl -fsSL https://raw.githubusercontent.com/walkernalley99-design/swing-updates/main/overgrow/install_cloud.sh | bash" && break
  echo "Server not ready yet, trying again in 20s..."; sleep 20
done

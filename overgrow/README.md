# OverGrow HQ updates

Update files for OverGrow HQ. The server checks `latest.json` every few hours and installs new versions by itself.
Settings, keys, leads and client data are never in here.

Cloud setup, in Google Cloud Shell:

    gcloud compute ssh swing --zone=us-central1-a -- "curl -fsSL https://raw.githubusercontent.com/walkernalley99-design/swing-updates/main/overgrow/install_cloud.sh | bash"

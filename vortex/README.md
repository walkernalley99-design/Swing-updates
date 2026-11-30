# Vortex updates

Update files for Vortex, the Solana meme coin bot. Every copy of Vortex checks `latest.json` here every few
hours and installs new versions by itself. Settings, keys, wallet and trade history are never in here.

- `latest.json`: the newest version, its download link and a checksum
- `Vortex-<version>.zip`: the program files
- `install_cloud.sh`: one-time setup on the cloud server (the same one Swing runs on)

Cloud setup, in Google Cloud Shell:

    gcloud compute ssh swing --zone=us-central1-a -- "curl -fsSL https://raw.githubusercontent.com/walkernalley99-design/swing-updates/main/vortex/install_cloud.sh | bash"

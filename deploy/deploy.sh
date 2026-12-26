# Runs on the EC2 server. The pipeline sets IMAGE and AWS_REGION.
set -eu

# On a new server, wait until Docker has been installed.
cloud-init status --wait >/dev/null 2>&1 || true

aws ecr get-login-password --region "$AWS_REGION" |
  docker login --username AWS --password-stdin "${IMAGE%%/*}"

# Pull first, so the old container keeps running if the download fails.
docker pull -q "$IMAGE"
docker rm -f invoice-api 2>/dev/null || true
docker run -d --name invoice-api --restart unless-stopped -p 8000:8000 "$IMAGE"

for attempt in 1 2 3 4 5 6 7 8 9 10; do
  if curl -fs http://localhost:8000/invoices >/dev/null; then
    echo "Healthy: $IMAGE"
    docker image prune -af >/dev/null
    exit 0
  fi
  sleep 2
done

echo "The app did not become healthy. Container logs:"
docker logs invoice-api 2>&1
exit 1

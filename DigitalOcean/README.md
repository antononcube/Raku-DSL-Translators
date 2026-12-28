# DigitalOcean deployment

`Dockerfile` builds the DSL translation service on Ubuntu 24.04 LTS with the
current Rakudo package repository, installs the package sets named by
`resources/zsh-*.sh`, and puts NGINX in front of the Raku process. NGINX
listens on port 8080; the application listens only on `127.0.0.1:9191`.

Build and run it from the repository root:

```sh
docker build -f DigitalOcean/Dockerfile -t dsl-translators:latest .
docker run -d --name dsl-translators \
  --restart unless-stopped \
  --read-only --tmpfs /tmp:rw,noexec,nosuid,size=64m \
  --cap-drop ALL --security-opt no-new-privileges:true \
  -p 80:8080 \
  -e LLM=ChatGPT \
  -e LLM_MODEL=YOUR_MODEL_NAME \
  -e OPENAI_API_KEY \
  dsl-translators:latest
```

Use Docker/DO secret handling for API keys; do not put credentials in build
arguments, image layers, source files, or the service's `/setup` query API.
`LLM` and `LLM_MODEL` configure the provider and model at container creation.
Provide the matching provider credential (for example, `OPENAI_API_KEY`) as a
runtime secret/environment variable. Changing either requires recreating the
container; exporting a variable through `docker exec` cannot alter the already
running Raku process.
Terminate TLS at a DigitalOcean Load Balancer (or another managed TLS endpoint)
and forward only the required HTTP traffic to this container. If TLS terminates
on the Droplet, publish `443:8080` only after adding a TLS server block and
certificate management.

## Droplet controls

The Docker image cannot secure the host's SSH service or DigitalOcean network.
Follow DigitalOcean's current [production-ready Droplet
setup](https://docs.digitalocean.com/products/droplets/getting-started/recommended-droplet-setup/):

- Use a current Ubuntu LTS Droplet, SSH keys, and a sudo non-root operator;
  disable password-based root SSH access with cloud-init/user data.
- Enable VPC, IPv6, monitoring/alerts, and automated backups when creating the
  Droplet.
- Apply a tag-based Cloud Firewall. Restrict port 22 to administrator source
  addresses. For a public direct deployment, allow TCP 80 and 443 only; when
  using a Load Balancer, allow the app port only from the load balancer/VPC.
- Regularly rebuild this image to receive Ubuntu, NGINX, Rakudo, and Raku
  ecosystem updates. Pin and scan the resulting image before promotion.

The service's `/is_ready` endpoint is the container health check and is a
suitable Load Balancer health-check path.

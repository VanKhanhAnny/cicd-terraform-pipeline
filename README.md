# CI/CD Terraform Pipeline

A working CI/CD pipeline that integrates **GitHub**, **GitHub Actions**, **Terraform**, and **Docker**. On every push to `main`, GitHub Actions (running on a self-hosted runner) builds a Node.js web server into a Docker image and deploys it with Terraform as a two-container stack: the app plus an nginx reverse proxy on a private Docker network.

```
push to main ──> GitHub Actions (self-hosted runner)
                   1. docker build  app image (tagged with commit SHA)
                   2. terraform init + apply (kreuzwerker/docker provider)
                   3. smoke test: HTTP check through nginx
                                        │
                   localhost:8080 ──> [nginx proxy] ──> [node app :3000]
                                        (cicd-demo-net Docker network)
```

## Repository layout

| Path | Purpose |
|---|---|
| `app/` | Node.js HTTP server (no dependencies) + Dockerfile |
| `terraform/main.tf` | Docker network, app container, nginx proxy container |
| `.github/workflows/deploy.yml` | Build, deploy, and verify on every push to `main` |

## Prerequisites

- Docker Desktop running
- Terraform >= 1.5
- (For CI) a self-hosted GitHub Actions runner on the Docker host

## Deploy manually

```powershell
docker build -t cicd-demo-app:local ./app
cd terraform
terraform init
terraform apply -auto-approve -var "app_image=cicd-demo-app:local"
```

## Test

```powershell
curl http://localhost:8080/          # JSON hello via nginx -> app
curl http://localhost:8080/health    # {"status":"ok"}
docker ps                            # cicd-demo-app + cicd-demo-proxy running
```

## Deploy via CI

Push any commit to `main` (or trigger **Build and Deploy** manually from the Actions tab). The workflow builds the image, applies Terraform, and fails the run if the deployed app does not answer the HTTP smoke test.

## Tear down

```powershell
cd terraform
terraform destroy -auto-approve
```

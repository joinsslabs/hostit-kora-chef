# HostIt: Kora Chef Recipe API

A small Node.js recipe API packaged with Docker and deployed to Azure Container Apps. This repository demonstrates building and publishing container images to Azure Container Registry, then deploying revisions and splitting ingress traffic between them.

The API currently serves a small, static recipe collection; it does not call an AI model.

## API

The service listens on port `8080` by default. Set the `PORT` environment variable to use a different port.

| Method | Path | Description |
| --- | --- | --- |
| `GET` | `/` | API information and example paths |
| `GET` | `/health` | Health check |
| `GET` | `/recipes` | List all recipes |
| `GET` | `/recipes?q=spicy` | Search recipe names and tags |
| `GET` | `/recipes/1` | Get a recipe by ID |

Search is case-insensitive and matches substrings in recipe names and tags. Responses are JSON. Unknown paths and recipe IDs return `404`.

## Run locally

Requirements: Node.js 20 or later and npm.

From the repository root:

```sh
cd recipe-api
npm start
```

In another terminal, try:

```sh
curl http://localhost:8080/health
curl "http://localhost:8080/recipes?q=spicy"
curl http://localhost:8080/recipes/1
```

## Build and run with Docker

From the repository root:

```sh
docker build -t recipe-api:local ./recipe-api
docker run --rm -p 8080:8080 recipe-api:local
```

Then visit `http://localhost:8080/health`.

## Deploy to Azure Container Apps

The [`deploy.sh`](./deploy.sh) script builds and pushes the `v1` and `v2` images to Azure Container Registry, creates an Azure Container Apps environment in **North Europe**, and deploys the API with external ingress. It then configures multiple revisions and assigns 80% of traffic to `v1` and 20% to `v2`.

Requirements:

- An Azure subscription and permission to create resource groups, a registry, and Container Apps resources.
- Azure CLI, signed in to the intended subscription.
- Bash, such as Azure Cloud Shell, WSL, or Git Bash.

Before deploying, review `deploy.sh`. It uses the resource group `rg-kora-ai`, Container Apps environment `kora-ai-env`, app `recipe-api`, and registry name `koraaiacr`. Azure Container Registry names must be globally unique; replace `koraaiacr` with an available name everywhere it appears in the script if needed.

Deploy from the repository root:

```sh
az login
az account set --subscription "<subscription-id-or-name>"
bash deploy.sh
```

The script prints the app's public hostname. Use it to check the deployment:

```sh
curl https://<app-hostname>/health
curl "https://<app-hostname>/recipes?q=spicy"
```

To inspect revisions and logs:

```sh
az containerapp revision list --resource-group rg-kora-ai --name recipe-api --output table
az containerapp logs show --resource-group rg-kora-ai --name recipe-api --type system
```

Azure resources may incur charges. Review the resources created by the script and remove them when they are no longer needed.

## Repository layout

```text
.
├── deploy.sh
└── recipe-api/
    ├── .dockerignore
    ├── Dockerfile
    ├── package.json
    └── server.js
```

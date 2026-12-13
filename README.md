# URL Shortener on Google Cloud: from source code to a running platform

![Terraform](https://img.shields.io/badge/Terraform-7B42BC?style=flat&logo=terraform&logoColor=white)
![Cloud Run](https://img.shields.io/badge/Cloud%20Run-4285F4?style=flat&logo=googlecloud&logoColor=white)
![Cloud SQL](https://img.shields.io/badge/Cloud%20SQL%20PostgreSQL-4169E1?style=flat&logo=postgresql&logoColor=white)
![GitHub Actions](https://img.shields.io/badge/GitHub%20Actions-2088FF?style=flat&logo=githubactions&logoColor=white)
![Python](https://img.shields.io/badge/Python%203.11-3776AB?style=flat&logo=python&logoColor=white)
![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg?style=flat)

> A URL shortener with click tracking, deployed on serverless infrastructure described with Terraform: services, database, secrets and permissions, checked by a CI pipeline.

## The challenge

The course handed out a working FastAPI application with secrets written in the source and a vulnerable dependency. **My job was to turn it into a cloud deployment** that can be created and destroyed with code, keeps secrets out of the repository and checks every change. Original assignment (Spanish): [`INSTRUCCIONES.md`](./docs/INSTRUCCIONES.md).

| At a glance | |
|---|---|
| **Type** | Cloud Services course, Universidad Nacional de Colombia (2026) |
| **My scope** | Architecture, infrastructure as code, secrets, IAM, dependency security, CI |
| **Provided by the course** | Application code and assignment |
| **Platform** | Cloud Run, Cloud SQL, Secret Manager, Artifact Registry, Cloud Build |

## Preview

![Creating a short link and tracking its clicks](./docs/img/preview.png)

Paste a long URL, get a six-character link and watch its click count.

## Architecture

```mermaid
flowchart LR
    user(["Browser"])
    web["<b>Frontend</b><br/>Cloud Run"]
    api["<b>Backend</b><br/>Cloud Run"]
    db[("<b>Cloud SQL</b><br/>PostgreSQL 15")]
    sm["Secret Manager<br/>db-password · shared-secret"]

    user -->|HTTPS| web
    web -->|"HTTPS + X-Shared-Secret"| api
    api -->|"/cloudsql socket"| db
    sm -.->|secret injection| web
    sm -.->|secret injection| api
```

### What happens when someone opens a short link

```mermaid
sequenceDiagram
    participant U as Browser
    participant F as Frontend
    participant B as Backend
    participant D as PostgreSQL
    U->>F: GET /{code}
    F->>B: GET /{code} + shared secret
    B->>D: UPDATE clicks = clicks + 1 RETURNING url
    D-->>B: destination URL
    B-->>F: 302
    F-->>U: 302 redirect
```

## Engineering decisions

| Decision | Benefit |
|---|---|
| Everything in Terraform, with remote state | The environment is reproducible and can be torn down in one command |
| One service account per service | Each one reads only the secrets it needs |
| Random passwords stored in Secret Manager | No credentials in the repository |
| Cloud SQL through its Unix socket, no authorized networks | No direct database access by IP |
| Buildpacks instead of Dockerfiles | Less image configuration to maintain |
| Images rebuilt on source hash changes | No unnecessary builds on `apply` |
| Constant-time secret comparison | Protects the check against timing attacks |
| Click counter updated in one statement | No lost clicks under concurrent visits |
| Vulnerable `starlette` version upgraded | Removes a known vulnerability from the starter code |

## API

The frontend is the public entry point. The backend requires the `X-Shared-Secret` header on every route except `/health` (and the API docs).

| Method | Backend route | Description |
|---|---|---|
| `GET` | `/health` | Health check |
| `POST` | `/links` | Create a short link (`http` or `https` only) |
| `GET` | `/links` | Latest 50 links |
| `GET` | `/links/{code}/stats` | Destination, clicks and creation date |
| `GET` | `/{code}` | Count the click and redirect |

Codes are six random characters from a 62-symbol alphabet (about 56.8 billion combinations), generated with Python's `secrets` module.

## Deploy

### Prerequisites
A Google Cloud project with billing enabled, `gcloud`, `terraform` (1.9 or later) and `git`.

### Steps

1. Authenticate: `gcloud auth login` and `gcloud auth application-default login`.
2. Create a Cloud Storage bucket for the Terraform state and set its name in `terraform/versions.tf`.
3. Configure your variables:

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars   # set project_id
```

4. Apply:

```bash
terraform init
terraform apply
terraform output frontend_url
```

Run `terraform destroy` to remove the resources.

## Testing and CI

Twelve unit tests cover code generation, secret enforcement, input validation, request forwarding and backend failures.

```bash
pip install -r app/requirements-dev.txt
(cd app/backend && pytest)
(cd app/frontend && pytest)
```

GitHub Actions runs on every push and pull request to `main`: `ruff` for style, the `pytest` suites of both services, `pip-audit` for vulnerable dependencies, and a buildpack build of both images.

## Project structure

```text
app/backend/         REST API and database access
app/frontend/        Web page and proxy to the backend
terraform/           Infrastructure as code
.github/workflows/   CI pipeline
docs/                Assignment and screenshot
```

## License

My own code in this repository is released under the MIT License. See [LICENSE](LICENSE).

locals {
  apis = toset([
    "serviceusage.googleapis.com",
    "run.googleapis.com",
    "artifactregistry.googleapis.com",
    "iam.googleapis.com",
    "iamcredentials.googleapis.com",
    "sts.googleapis.com",
  ])

  repo_url  = "${var.region}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.site.repository_id}"
  image_uri = "${local.repo_url}/${var.service_name}:${var.image_tag}"

  public_files = fileset("${path.module}/../public", "**")
  public_hash = sha256(join("", [
    for f in local.public_files : filesha256("${path.module}/../public/${f}")
  ]))
}

resource "google_project_service" "apis" {
  for_each = local.apis

  project                    = var.project_id
  service                    = each.key
  disable_on_destroy         = var.disable_apis_on_destroy
  disable_dependent_services = true
}

resource "google_artifact_registry_repository" "site" {
  project       = var.project_id
  location      = var.region
  repository_id = var.service_name
  description   = "Container images for ${var.service_name}"
  format        = "DOCKER"

  depends_on = [google_project_service.apis["artifactregistry.googleapis.com"]]
}

resource "google_service_account" "deployer_sa" {
  project      = var.project_id
  account_id   = var.deployer_sa_id
  display_name = "GitHub Actions Deployer SA (${var.service_name})"

  depends_on = [google_project_service.apis["iam.googleapis.com"]]
}

resource "google_service_account" "runtime_sa" {
  project      = var.project_id
  account_id   = var.runtime_sa_id
  display_name = "Cloud Run Runtime SA (${var.service_name})"

  depends_on = [google_project_service.apis["iam.googleapis.com"]]
}

resource "google_iam_workload_identity_pool" "github" {
  project                   = var.project_id
  workload_identity_pool_id = var.wif_pool_id
  display_name              = var.wif_pool_display_name
  description               = "OIDC pool for ${var.github_owner}/${var.github_repo}"

  depends_on = [
    google_project_service.apis["iam.googleapis.com"],
    google_project_service.apis["iamcredentials.googleapis.com"],
    google_project_service.apis["sts.googleapis.com"],
  ]
}

resource "google_iam_workload_identity_pool_provider" "github" {
  project                            = var.project_id
  workload_identity_pool_id          = google_iam_workload_identity_pool.github.workload_identity_pool_id
  workload_identity_pool_provider_id = var.wif_provider_id
  display_name                       = "GitHub OIDC Provider"

  attribute_mapping = {
    "google.subject"       = "assertion.sub"
    "attribute.actor"      = "assertion.actor"
    "attribute.repository" = "assertion.repository"
    "attribute.ref"        = "assertion.ref"
  }

  attribute_condition = "assertion.repository == '${var.github_owner}/${var.github_repo}' && assertion.ref == '${var.github_branch}'"

  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

resource "google_service_account_iam_member" "wif_binding" {
  service_account_id = google_service_account.deployer_sa.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/attribute.repository/${var.github_owner}/${var.github_repo}"
}

resource "google_service_account_iam_member" "deployer_acts_as_runtime" {
  service_account_id = google_service_account.runtime_sa.name
  role               = "roles/iam.serviceAccountUser"
  member             = "serviceAccount:${google_service_account.deployer_sa.email}"
}

resource "google_project_iam_member" "deployer_ar_writer" {
  project = var.project_id
  role    = "roles/artifactregistry.writer"
  member  = "serviceAccount:${google_service_account.deployer_sa.email}"
}

resource "google_project_iam_member" "deployer_run_admin" {
  project = var.project_id
  role    = "roles/run.admin"
  member  = "serviceAccount:${google_service_account.deployer_sa.email}"
}

resource "terraform_data" "docker_image" {
  triggers_replace = [
    var.image_tag,
    local.public_hash,
    filesha256("${path.module}/../Dockerfile"),
    filesha256("${path.module}/../nginx.conf"),
  ]

  provisioner "local-exec" {
    working_dir = "${path.module}/.."
    interpreter = ["/bin/bash", "-c"]
    command     = <<-EOT
      set -euo pipefail
      if [ -n "${var.credentials_file}" ] && [ -f "${var.credentials_file}" ]; then
        TOKEN=$(python3 -c '
import json, sys, urllib.request, urllib.parse
with open(sys.argv[1]) as f:
    cfg = json.load(f)
# If a service account impersonation credential config is used, exchange via STS/IAM or gcloud-free token helper
if "service_account_impersonation_url" in cfg:
    raise SystemExit("Use OAuth access token env or pre-logged-in docker config")
' "${var.credentials_file}" 2>/dev/null || true)
      fi
      if [ -n "$${GOOGLE_OAUTH_ACCESS_TOKEN:-}" ]; then
        echo "$${GOOGLE_OAUTH_ACCESS_TOKEN}" | docker login -u oauth2accesstoken --password-stdin "${var.region}-docker.pkg.dev"
      fi
      docker build -t "${local.image_uri}" .
      docker push "${local.image_uri}"
    EOT
  }

  depends_on = [
    google_artifact_registry_repository.site,
    google_project_iam_member.deployer_ar_writer,
  ]
}

resource "google_cloud_run_v2_service" "site" {
  project  = var.project_id
  name     = var.service_name
  location = var.region
  ingress  = "INGRESS_TRAFFIC_ALL"

  template {
    service_account = google_service_account.runtime_sa.email

    scaling {
      min_instance_count = 0
      max_instance_count = 2
    }

    containers {
      image = local.image_uri

      ports {
        container_port = 8080
      }

      resources {
        limits = {
          cpu    = "1"
          memory = var.container_memory
        }
        cpu_idle = var.cpu_idle
      }
    }
  }

  depends_on = [
    google_project_service.apis["run.googleapis.com"],
    google_service_account_iam_member.deployer_acts_as_runtime,
    google_project_iam_member.deployer_run_admin,
    terraform_data.docker_image,
  ]
}

resource "google_cloud_run_v2_service_iam_member" "public_invoker" {
  project  = var.project_id
  location = google_cloud_run_v2_service.site.location
  name     = google_cloud_run_v2_service.site.name
  role     = "roles/run.invoker"
  member   = "allUsers"
}

terraform {
  required_version = ">= 1.6.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 6.0.0"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

variable "project_id" {
  type        = string
  description = "GCP project ID"
  default     = "ramabhadran-sandbox"
}

variable "region" {
  type        = string
  description = "GCP region for Artifact Registry and Cloud Run"
  default     = "asia-south1"
}

variable "repository_id" {
  type        = string
  description = "Artifact Registry Docker repository name"
  default     = "swaathi-scientific-solutions"
}

variable "image_name" {
  type        = string
  description = "Container image name inside Artifact Registry"
  default     = "swaathi-scientific-solutions-crun"
}

variable "image_tag" {
  type        = string
  description = "Tag applied during gcloud builds submit and referenced by Cloud Run"
  default     = "latest"
}

variable "app_context_dir" {
  type        = string
  description = "Path from the Terraform working directory to the Dockerfile build context"
  default     = ".."
}

variable "always_rebuild" {
  type        = bool
  description = "If true, forces gcloud builds submit on every terraform apply"
  default     = true
}

variable "service_name" {
  type        = string
  description = "Cloud Run service name"
  default     = "swaathi-scientific-solutions-crun"
}

variable "service_account_id" {
  type        = string
  description = "Dedicated Cloud Run runtime service account ID (6-30 chars)"
  default     = "swaathi-sci-crun-sa"
}

variable "allow_unauthenticated" {
  type        = bool
  description = "Set to true for a public static website"
  default     = true
}

variable "max_instance_count" {
  type        = number
  description = "Upper autoscaling cap to protect against runaway billing"
  default     = 3
}

variable "keep_image_versions" {
  type        = number
  description = "Number of most recent image versions to retain in Artifact Registry"
  default     = 3
}

locals {
  required_apis = [
    "run.googleapis.com",
    "artifactregistry.googleapis.com",
    "cloudbuild.googleapis.com",
    "iam.googleapis.com",
  ]

  repo_base = "${var.region}-docker.pkg.dev/${var.project_id}/${var.repository_id}"
  image_uri = "${local.repo_base}/${var.image_name}:${var.image_tag}"

  context_files = setunion(
    fileset(var.app_context_dir, "Dockerfile"),
    fileset(var.app_context_dir, "nginx.conf"),
    fileset(var.app_context_dir, "public/**"),
  )
  context_hash = sha256(join("", [
    for f in sort(tolist(local.context_files)) : filesha256("${var.app_context_dir}/${f}")
  ]))
}

resource "google_project_service" "enabled" {
  for_each = toset(local.required_apis)

  project            = var.project_id
  service            = each.value
  disable_on_destroy = false
}

resource "google_service_account" "cloud_run_runtime" {
  account_id   = var.service_account_id
  display_name = "Cloud Run Runtime SA (${var.service_name})"
  project      = var.project_id

  depends_on = [google_project_service.enabled]
}

resource "google_project_iam_member" "cloud_run_log_writer" {
  project = var.project_id
  role    = "roles/logging.logWriter"
  member  = "serviceAccount:${google_service_account.cloud_run_runtime.email}"
}

resource "google_artifact_registry_repository" "docker_repo" {
  location      = var.region
  repository_id = var.repository_id
  description   = "Docker images for ${var.service_name} (auto-pruned for minimal storage cost)"
  format        = "DOCKER"
  project       = var.project_id

  cleanup_policy_dry_run = false

  cleanup_policies {
    id     = "keep-most-recent"
    action = "KEEP"

    most_recent_versions {
      keep_count = var.keep_image_versions
    }
  }

  cleanup_policies {
    id     = "delete-untagged-after-1d"
    action = "DELETE"

    condition {
      tag_state  = "UNTAGGED"
      older_than = "86400s"
    }
  }

  cleanup_policies {
    id     = "delete-old-tagged-after-14d"
    action = "DELETE"

    condition {
      tag_state  = "TAGGED"
      older_than = "1209600s"
    }
  }

  depends_on = [google_project_service.enabled]
}

resource "terraform_data" "build_image" {
  triggers_replace = [
    local.context_hash,
    local.image_uri,
    var.always_rebuild ? timestamp() : "static",
  ]

  provisioner "local-exec" {
    command = "gcloud builds submit \"${var.app_context_dir}\" --project=\"${var.project_id}\" --region=\"${var.region}\" --tag=\"${local.image_uri}\""
  }

  depends_on = [
    google_project_service.enabled,
    google_artifact_registry_repository.docker_repo,
  ]
}

resource "google_cloud_run_v2_service" "web" {
  name                = var.service_name
  location            = var.region
  project             = var.project_id
  ingress             = "INGRESS_TRAFFIC_ALL"
  deletion_protection = false

  template {
    service_account = google_service_account.cloud_run_runtime.email

    scaling {
      min_instance_count = 0
      max_instance_count = var.max_instance_count
    }

    max_instance_request_concurrency = 80

    containers {
      image = local.image_uri

      ports {
        container_port = 8080
      }

      resources {
        limits = {
          cpu    = "1"
          memory = "256Mi"
        }
        cpu_idle          = true
        startup_cpu_boost = false
      }
    }
  }

  depends_on = [
    google_project_service.enabled,
    google_artifact_registry_repository.docker_repo,
    google_service_account.cloud_run_runtime,
    terraform_data.build_image,
  ]

  lifecycle {
    replace_triggered_by = [
      terraform_data.build_image,
    ]
    ignore_changes = [
      client,
      client_version,
    ]
  }
}

resource "google_cloud_run_v2_service_iam_member" "public_invoker" {
  count = var.allow_unauthenticated ? 1 : 0

  project  = var.project_id
  location = var.region
  name     = google_cloud_run_v2_service.web.name
  role     = "roles/run.invoker"
  member   = "allUsers"
}

output "service_url" {
  value = google_cloud_run_v2_service.web.uri
}

output "runtime_service_account" {
  value = google_service_account.cloud_run_runtime.email
}

output "artifact_registry_repo" {
  value = local.repo_base
}

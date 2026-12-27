variable "project_id" {
  type        = string
  description = "GCP project ID"
}

variable "region" {
  type        = string
  default     = "asia-south1"
  description = "GCP region for Cloud Run and Artifact Registry"
}

variable "service_name" {
  type        = string
  description = "Cloud Run service name and Artifact Registry repo ID"
}

variable "github_owner" {
  type        = string
  description = "GitHub username or organization"
}

variable "github_repo" {
  type        = string
  description = "GitHub repository name"
}

variable "github_branch" {
  type        = string
  default     = "refs/heads/main"
  description = "Git ref allowed to authenticate via WIF"
}

variable "wif_pool_id" {
  type        = string
  default     = "github-pool-swaathi"
  description = "Workload Identity Pool ID"
}

variable "wif_pool_display_name" {
  type        = string
  default     = "GitHub Actions Swaathi"
  description = "Workload Identity Pool display name (max 32 chars)"
}

variable "wif_provider_id" {
  type        = string
  default     = "github-oidc"
  description = "Workload Identity Provider ID"
}

variable "deployer_sa_id" {
  type        = string
  default     = "swaathi-sci-gha-sa"
  description = "Service account ID for GitHub Actions deployer"
}

variable "runtime_sa_id" {
  type        = string
  default     = "swaathi-sci-run-sa"
  description = "Service account ID for Cloud Run runtime"
}

variable "container_memory" {
  type        = string
  default     = "256Mi"
  description = "Cloud Run container memory limit"
}

variable "cpu_idle" {
  type        = bool
  default     = true
  description = "Throttle CPU when not handling requests (required for memory < 512Mi)"
}

variable "disable_apis_on_destroy" {
  type        = bool
  default     = false
  description = "Whether to disable project APIs on terraform destroy"
}

variable "image_tag" {
  type        = string
  default     = "latest"
  description = "Docker image tag to build, push, and deploy"
}

variable "credentials_file" {
  type        = string
  default     = ""
  description = "Optional path to WIF/GCP credentials JSON for Docker registry login"
}

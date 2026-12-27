variable "project_id" {
  type        = string
  description = "GCP Project ID"
}

variable "region" {
  type        = string
  default     = "asia-south1"
  description = "Cloud Run and Artifact Registry region"
}

variable "service_name" {
  type        = string
  default     = "swaathi-scientific-solutions"
  description = "Cloud Run service and Artifact Registry repository name"
}

variable "runtime_sa_account_id" {
  type        = string
  default     = "swaathi-sci-run-sa"
  description = "Service account ID for Cloud Run runtime (max 30 chars)"
}

variable "deployer_sa_account_id" {
  type        = string
  default     = "swaathi-sci-gha-sa"
  description = "Service account ID for GitHub Actions deployer (max 30 chars)"
}

variable "wif_pool_id" {
  type        = string
  default     = "github-pool-swaathi"
  description = "Workload Identity Pool ID for GitHub Actions"
}

variable "wif_provider_id" {
  type        = string
  default     = "github-oidc"
  description = "Workload Identity Provider ID for GitHub OIDC"
}

variable "github_owner" {
  type        = string
  description = "GitHub username or organization owning the repository"
}

variable "github_repo" {
  type        = string
  description = "GitHub repository name (without owner)"
}

variable "github_branch" {
  type        = string
  default     = "refs/heads/main"
  description = "Git ref permitted to authenticate via WIF"
}

variable "disable_apis_on_destroy" {
  type        = bool
  default     = true
  description = "Attempt to disable APIs managed by this stack during terraform destroy"
}

variable "initial_image" {
  type        = string
  default     = "us-docker.pkg.dev/cloudrun/container/hello"
  description = "Initial container image before GitHub Actions pushes the first build"
}

variable "min_instances" {
  type        = number
  default     = 0
  description = "Minimum Cloud Run instances"
}

variable "max_instances" {
  type        = number
  default     = 2
  description = "Maximum Cloud Run instances"
}

variable "memory_limit" {
  type        = string
  default     = "256Mi"
  description = "Container memory limit"
}

variable "cpu_limit" {
  type        = string
  default     = "1"
  description = "Container CPU limit"
}

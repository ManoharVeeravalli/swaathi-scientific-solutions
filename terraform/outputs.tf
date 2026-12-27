output "service_url" {
  value       = google_cloud_run_v2_service.site.uri
  description = "Cloud Run service URL"
}

output "artifact_registry_url" {
  value       = local.repo_url
  description = "Artifact Registry Docker repository URL"
}

output "runtime_service_account_email" {
  value       = google_service_account.runtime_sa.email
  description = "Runtime service account email for Cloud Run"
}

output "deployer_service_account_email" {
  value       = google_service_account.deployer_sa.email
  description = "Deployer service account email for GitHub Actions"
}

output "wif_provider_name" {
  value       = google_iam_workload_identity_pool_provider.github.name
  description = "Full WIF provider resource name for GitHub Actions secret GCP_WIF_PROVIDER"
}

output "artifact_registry_repository" {
  description = "Artifact Registry repository that stores the application image."
  value       = google_artifact_registry_repository.app.name
}

output "container_image_uri" {
  description = "Full image URI expected by the Cloud Run service."
  value       = "${var.gcp_region}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.app.repository_id}/${var.image_name}:${var.image_tag}"
}

output "cloud_run_url" {
  description = "Public URL for the Cloud Run application."
  value       = google_cloud_run_v2_service.app.uri
}

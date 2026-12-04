variable "project_id" {
  description = "Google Cloud project ID in which the application would be hosted."
  type        = string
}

variable "gcp_region" {
  description = "Google Cloud region for Artifact Registry and Cloud Run."
  type        = string
  default     = "us-central1"
}

variable "repository_name" {
  description = "Artifact Registry Docker repository name."
  type        = string
  default     = "bdacc-images"
}

variable "service_name" {
  description = "Cloud Run service name."
  type        = string
  default     = "bdacc-app"
}

variable "image_name" {
  description = "Name of the application's container image."
  type        = string
  default     = "bdacc-app"
}

variable "image_tag" {
  description = "Container image tag Cloud Run should use."
  type        = string
  default     = "latest"
}

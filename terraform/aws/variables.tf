variable "aws_region" {
  description = "AWS region where the application infrastructure would be created."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Short name used to identify the application resources."
  type        = string
  default     = "bdacc-app"
}

variable "image_tag" {
  description = "Container image tag App Runner should use from ECR."
  type        = string
  default     = "latest"
}

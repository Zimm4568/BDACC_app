output "ecr_repository_url" {
  description = "ECR repository URL where the application image would be stored."
  value       = aws_ecr_repository.app.repository_url
}

output "app_runner_url" {
  description = "Public URL for the App Runner application."
  value       = "https://${aws_apprunner_service.app.service_url}"
}

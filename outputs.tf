output "version_url" {
  description = "URL of the version endpoint on the host."
  value       = "http://localhost:${var.host_port}/api/version"
}

output "release_status" {
  description = "Helm release status."
  value       = helm_release.app.status
}

output "chart_version" {
  description = "Chart version deployed."
  value       = helm_release.app.version
}

output "url" {
  description = "Rancher URL. The certificate is self-signed, so the browser shows a warning."
  value       = "https://${var.hostname}:${var.host_https_port}"
}

output "bootstrap_password" {
  description = "Initial admin password. Read it with: terraform output -raw bootstrap_password"
  value       = random_password.bootstrap.result
  sensitive   = true
}

output "url" {
  description = "Rancher URL. The certificate is self-signed, so the browser shows a warning."
  value       = local.api_url
}

output "admin_password" {
  description = "Password of the admin user. Read it with: terraform output -raw admin_password"
  value       = rancher2_bootstrap.admin.current_password
  sensitive   = true
}

output "dev_cluster_id" {
  description = "Rancher ID of dev-cluster, empty when registration is disabled."
  value       = var.register_dev_cluster ? rancher2_cluster.dev[0].id : ""
}

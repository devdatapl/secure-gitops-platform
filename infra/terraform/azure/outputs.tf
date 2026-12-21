output "cluster_name" {
  value = azurerm_kubernetes_cluster.this.name
}

output "oidc_issuer_url" {
  value = azurerm_kubernetes_cluster.this.oidc_issuer_url
}

output "workload_identity_client_id" {
  description = "Put into the ServiceAccount annotation azure.workload.identity/client-id."
  value       = azurerm_user_assigned_identity.workload.client_id
}

output "github_deploy_client_id" {
  description = "AZURE_CLIENT_ID for azure/login in GitHub Actions (no client secret needed)."
  value       = azurerm_user_assigned_identity.github.client_id
}

output "key_vault_uri" {
  value = azurerm_key_vault.this.vault_uri
}

variable "prefix" {
  description = "Short name used in all resource names."
  type        = string
  default     = "sgp"
}

variable "location" {
  description = "Azure region. Germany West Central keeps data in Germany."
  type        = string
  default     = "germanywestcentral"
}

variable "github_repository" {
  description = "owner/name of the GitHub repository allowed to deploy via OIDC."
  type        = string
}

variable "admin_group_object_ids" {
  description = "Entra ID groups that get cluster-admin through Azure RBAC."
  type        = list(string)
  default     = []
}

variable "allowed_ip_ranges" {
  description = "Public CIDR ranges of administrators (office, VPN) allowed to reach the AKS API server and Key Vault."
  type        = list(string)

  validation {
    condition     = length(var.allowed_ip_ranges) > 0 && !contains(var.allowed_ip_ranges, "0.0.0.0/0")
    error_message = "List at least one range and do not open access to 0.0.0.0/0."
  }
}

variable "node_vm_size" {
  type    = string
  default = "Standard_D2s_v5"
}

variable "tags" {
  type = map(string)
  default = {
    project    = "secure-gitops-platform"
    managed_by = "terraform"
  }
}

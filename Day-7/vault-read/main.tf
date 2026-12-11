terraform {
  required_providers {
    vault = {
      source  = "hashicorp/vault"
      version = "~> 4.0"
    }
  }
}

provider "vault" {
  address = var.vault_address
}

data "vault_kv_secret_v2" "test" {
  mount = "secret"
  name  = "test-secret"
}

output "vault_secret_value" {
  value     = data.vault_kv_secret_v2.test.data["foo"]
  sensitive = true
}

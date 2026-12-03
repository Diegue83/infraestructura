output "ip_publica" {
  description = "IP pública de la VM"
  value       = azurerm_public_ip.pip.ip_address
}

output "fqdn" {
  description = "Nombre DNS de la VM"
  value       = azurerm_public_ip.pip.fqdn
}

output "usuario" {
  description = "Usuario administrador"
  value       = var.usuario_admin
}

output "ssh" {
  description = "Comando de conexión"
  value       = "ssh -i ~/.ssh/devops_azure ${var.usuario_admin}@${azurerm_public_ip.pip.ip_address}"
}

output "urls" {
  description = "URLs públicas de los servicios"
  value = {
    frontend   = "http://${azurerm_public_ip.pip.fqdn}:${var.puertos_publicos["frontend"]}"
    api_health = "http://${azurerm_public_ip.pip.fqdn}:${var.puertos_publicos["api"]}/actuator/health"
    grafana    = "http://${azurerm_public_ip.pip.fqdn}:${var.puertos_publicos["grafana"]}"
  }
}

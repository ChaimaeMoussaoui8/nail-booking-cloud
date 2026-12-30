output "public_ip" {
  value = azurerm_public_ip.app.ip_address
}

output "catalog_url" {
  value = "http://${azurerm_public_ip.app.ip_address}:8001"
}

output "appointments_url" {
  value = "http://${azurerm_public_ip.app.ip_address}:8002"
}

output "ssh_command" {
  value = "ssh -i ~/.ssh/nail_azure ${var.admin_username}@${azurerm_public_ip.app.ip_address}"
}

output "resource_group_name" {
  value = azurerm_resource_group.main.name
}

output "vm_name" {
  value = azurerm_linux_virtual_machine.app.name
}

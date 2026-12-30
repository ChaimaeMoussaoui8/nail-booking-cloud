variable "subscription_id" {
  type = string
}

variable "location" {
  type    = string
  default = "spaincentral"

  validation {
    condition     = contains(["spaincentral", "germanywestcentral", "italynorth", "polandcentral", "austriaeast", "francecentral", "westeurope", "northeurope", "swedencentral"], var.location)
    error_message = "La región debe estar en la Unión Europea (RGPD)."
  }
}

variable "resource_group_name" {
  type    = string
  default = "rg-nail-booking"
}

variable "vnet_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  type    = string
  default = "10.0.1.0/24"
}

variable "private_subnet_cidr" {
  type    = string
  default = "10.0.2.0/24"
}

variable "admin_cidr" {
  type = string
}

variable "vm_size" {
  type    = string
  default = "Standard_B2ts_v2"
}

variable "admin_username" {
  type    = string
  default = "azureuser"
}

variable "ssh_public_key" {
  type = string
}

variable "data_disk_size_gb" {
  type    = number
  default = 8
}

variable "catalog_image" {
  type    = string
  default = "ghcr.io/chaimaemoussaoui8/nail-booking-catalog"
}

variable "appointments_image" {
  type    = string
  default = "ghcr.io/chaimaemoussaoui8/nail-booking-appointments"
}

variable "db_user" {
  type    = string
  default = "citas"
}

variable "db_name" {
  type    = string
  default = "citas"
}

variable "db_password" {
  type      = string
  sensitive = true
}

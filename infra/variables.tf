variable "subscription_id" {
  type        = string
  description = "Azure subscription id (from az account show)"
}

variable "location" {
  type    = string
  default = "southeastasia"
}

variable "name" {
  type    = string
  default = "dotnet-commerce-events"
}

variable "image_tag" {
  type    = string
  default = "v1"
}

variable "sql_location" {
  type        = string
  default     = ""
  description = "Region for the SQL server when the main region does not accept new servers. Empty means var.location."
}

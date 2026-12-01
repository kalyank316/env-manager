variable "tfc_org" {
  description = "Terraform Cloud organisation"
  type        = string
  default     = "kalyankumar316"
}

variable "ttl_hours" {
  description = "Ephemeral workspace TTL in hours"
  type        = number
  default     = 24
}

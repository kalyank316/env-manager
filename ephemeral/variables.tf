variable "tfc_org" {
  description = "Terraform Cloud organisation"
  type        = string
  default     = "kalyankumar316"
}

variable "mr_number" {
  description = "MR/PR number"
  type        = string
}

variable "mr_branch" {
  description = "MR branch name (recorded in workspace description)"
  type        = string
  default     = "main"
}

variable "ttl_hours" {
  description = "Ephemeral workspace TTL in hours"
  type        = number
  default     = 24
}

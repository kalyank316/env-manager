variable "tfc_org" {
  description = "Terraform Cloud organisation"
  type        = string
  default     = "kalyankumar316"
}

variable "vpc_cidrs" {
  description = "VPC CIDR per environment — distinct to avoid collisions"
  type        = map(string)
  default = {
    prod = "10.0.0.0/16"
    nft  = "10.1.0.0/16"
    qa   = "10.2.0.0/16"
    dev  = "10.3.0.0/16"
  }
}

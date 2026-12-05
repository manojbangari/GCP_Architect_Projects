
variable "project_id" {
  description = "GCP project ID"
  type        = string
}

variable "region" {
  description = "GCP region"
  type        = string
  default     = "asia-south1"
}

variable "cluster_name" {
  type    = string
  default = "gke-neg-lab"
}

variable "network_name" {
  type    = string
  default = "gke-neg-vpc"
}

variable "subnet_name" {
  type    = string
  default = "gke-neg-subnet"
}

variable "node_count" {
  description = "Initial nodes per zone"
  type        = number
  default     = 1
}


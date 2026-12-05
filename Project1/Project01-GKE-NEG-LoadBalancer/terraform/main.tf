
locals {
  required_apis = [
    "compute.googleapis.com",
    "container.googleapis.com",
    "iam.googleapis.com",
    "cloudresourcemanager.googleapis.com",
    "logging.googleapis.com",
    "monitoring.googleapis.com"
  ]
}

resource "google_project_service" "apis" {
  for_each           = toset(local.required_apis)
  project            = var.project_id
  service            = each.value
  disable_on_destroy = false
}

# VPC
resource "google_compute_network" "vpc" {
  name                    = var.network_name
  auto_create_subnetworks = false

  depends_on = [google_project_service.apis]
}

# Regional subnet with secondary ranges for GKE
resource "google_compute_subnetwork" "subnet" {
  name          = var.subnet_name
  region        = var.region
  network       = google_compute_network.vpc.id
  ip_cidr_range = "10.10.0.0/20"

  secondary_ip_range {
    range_name    = "gke-pods"
    ip_cidr_range = "10.20.0.0/16"
  }

  secondary_ip_range {
    range_name    = "gke-services"
    ip_cidr_range = "10.30.0.0/20"
  }

  private_ip_google_access = true
}

# Dedicated node service account
resource "google_service_account" "gke_nodes" {
  account_id   = "gke-neg-node-sa"
  display_name = "GKE NEG Lab Node Service Account"
}

resource "google_project_iam_member" "node_roles" {
  for_each = toset([
    "roles/logging.logWriter",
    "roles/monitoring.metricWriter",
    "roles/monitoring.viewer"
  ])

  project = var.project_id
  role    = each.value
  member  = "serviceAccount:${google_service_account.gke_nodes.email}"
}

# Regional GKE Standard cluster
resource "google_container_cluster" "gke" {
  name     = var.cluster_name
  location = var.region

  network    = google_compute_network.vpc.id
  subnetwork = google_compute_subnetwork.subnet.id

  networking_mode = "VPC_NATIVE"

  remove_default_node_pool = true
  initial_node_count       = 1

  deletion_protection = false

  release_channel {
    channel = "REGULAR"
  }

  ip_allocation_policy {
    cluster_secondary_range_name  = "gke-pods"
    services_secondary_range_name = "gke-services"
  }

  addons_config {
    http_load_balancing {
      disabled = false
    }
  }

  workload_identity_config {
    workload_pool = "${var.project_id}.svc.id.goog"
  }

  logging_config {
    enable_components = [
      "SYSTEM_COMPONENTS",
      "WORKLOADS"
    ]
  }

  monitoring_config {
    enable_components = [
      "SYSTEM_COMPONENTS"
    ]
  }

  depends_on = [
    google_project_service.apis,
    google_project_iam_member.node_roles
  ]
}

# Regional node pool: one node in each of three zones initially
resource "google_container_node_pool" "primary" {
  name     = "gke-neg-node-pool"
  location = var.region
  cluster  = google_container_cluster.gke.name

  initial_node_count = var.node_count

  autoscaling {
    min_node_count = 1
    max_node_count = 3
  }

  management {
    auto_repair  = true
    auto_upgrade = true
  }

  node_config {
    machine_type    = "e2-standard-2"
    service_account = google_service_account.gke_nodes.email

    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]

    labels = {
      environment = "lab"
      workload    = "gke-neg"
    }

    tags = ["gke-neg-node"]
  }
}

# Global static IP for the external Application Load Balancer
resource "google_compute_global_address" "ingress_ip" {
  name = "gke-neg-ingress-ip"

  depends_on = [google_project_service.apis]
}

# Cloud Armor policy
resource "google_compute_security_policy" "armor" {
  name        = "gke-neg-cloud-armor"
  description = "Cloud Armor policy for GKE NEG lab"

  # Example deny rule using a documentation-only IP range.
  # Replace with a real test IP only if you control that source.
  rule {
    action      = "deny(403)"
    priority    = 1000
    description = "Block documentation test IP range"

    match {
      versioned_expr = "SRC_IPS_V1"

      config {
        src_ip_ranges = ["198.51.100.0/24"]
      }
    }
  }

  # Basic SQL injection WAF rule
  rule {
    action      = "deny(403)"
    priority    = 1100
    description = "Block SQL injection patterns"

    match {
      expr {
        expression = "evaluatePreconfiguredWaf('sqli-v33-stable')"
      }
    }
  }

  # Basic XSS WAF rule
  rule {
    action      = "deny(403)"
    priority    = 1200
    description = "Block XSS patterns"

    match {
      expr {
        expression = "evaluatePreconfiguredWaf('xss-v33-stable')"
      }
    }
  }

  # Default allow rule is required
  rule {
    action      = "allow"
    priority    = 2147483647
    description = "Default allow"

    match {
      versioned_expr = "SRC_IPS_V1"

      config {
        src_ip_ranges = ["*"]
      }
    }
  }

  depends_on = [google_project_service.apis]
}


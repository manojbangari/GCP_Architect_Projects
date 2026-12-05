
output "cluster_name" {
  value = google_container_cluster.gke.name
}

output "cluster_region" {
  value = google_container_cluster.gke.location
}

output "vpc_name" {
  value = google_compute_network.vpc.name
}

output "subnet_name" {
  value = google_compute_subnetwork.subnet.name
}

output "ingress_static_ip" {
  value = google_compute_global_address.ingress_ip.address
}

output "cloud_armor_policy" {
  value = google_compute_security_policy.armor.name
}


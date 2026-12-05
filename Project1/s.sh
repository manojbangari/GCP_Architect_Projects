
#!/bin/bash

PROJECT="Project01-GKE-NEG-LoadBalancer"

# Create directories
mkdir -p "$PROJECT/terraform"
mkdir -p "$PROJECT/kubernetes"

# Create Terraform files
touch "$PROJECT/terraform/versions.tf"
touch "$PROJECT/terraform/variables.tf"
touch "$PROJECT/terraform/main.tf"
touch "$PROJECT/terraform/outputs.tf"
touch "$PROJECT/terraform/terraform.tfvars"

# Create Kubernetes files
touch "$PROJECT/kubernetes/namespace.yaml"
touch "$PROJECT/kubernetes/deployment.yaml"
touch "$PROJECT/kubernetes/service.yaml"
touch "$PROJECT/kubernetes/backendconfig.yaml"
touch "$PROJECT/kubernetes/managed-certificate.yaml"
touch "$PROJECT/kubernetes/ingress.yaml"

# Create README
touch "$PROJECT/README.md"

echo "Project structure created successfully!"

# Display structure
tree "$PROJECT"


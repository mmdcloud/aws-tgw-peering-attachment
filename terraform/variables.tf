variable "project" {
  description = "Project/resource name prefix used for all resource tags and names."
  type        = string
  default     = "tgw-peer-demo"
}

# --- CIDR blocks ---

variable "use1_vpc_cidr" {
  description = "CIDR block for the us-east-1 VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "use1_subnet_a_cidr" {
  description = "CIDR for us-east-1 subnet in AZ-a."
  type        = string
  default     = "10.0.1.0/24"
}

variable "use1_subnet_b_cidr" {
  description = "CIDR for us-east-1 subnet in AZ-b."
  type        = string
  default     = "10.0.2.0/24"
}

variable "aps1_vpc_cidr" {
  description = "CIDR block for the ap-south-1 VPC."
  type        = string
  default     = "10.1.0.0/16"
}

variable "aps1_subnet_a_cidr" {
  description = "CIDR for ap-south-1 subnet in AZ-a."
  type        = string
  default     = "10.1.1.0/24"
}

variable "aps1_subnet_b_cidr" {
  description = "CIDR for ap-south-1 subnet in AZ-b."
  type        = string
  default     = "10.1.2.0/24"
}

# --- EC2 ---

variable "instance_type" {
  description = "EC2 instance type for all test instances."
  type        = string
  default     = "t3.micro"
}

# --- Tags ---

variable "common_tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default = {
    Project     = "tgw-peer-demo"
    ManagedBy   = "Terraform"
    Environment = "demo"
  }
}
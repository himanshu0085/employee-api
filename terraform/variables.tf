variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "project" {
  type    = string
  default = "otms"
}

variable "environment" {
  type    = string
  default = "dev"
}

variable "vpc_cidr" {
  type    = string
  default = "10.10.0.0/16"
}

# Public subnets (non-overlapping)
variable "public_subnet_cidr_a" {
  type    = string
  default = "10.10.10.0/24"
}

variable "public_subnet_cidr_b" {
  type    = string
  default = "10.10.20.0/24"
}

# Private subnets (non-overlapping)
variable "private_subnet_cidr_a" {
  type    = string
  default = "10.10.30.0/24"
}

variable "private_subnet_cidr_b" {
  type    = string
  default = "10.10.40.0/24"
}

variable "app_instance_type" {
  type    = string
  default = "t3.micro"
}

variable "scylla_instance_type" {
  type    = string
  default = "t3.small"
}

variable "redis_instance_type" {
  type    = string
  default = "t3.small"
}

variable "app_image" {
  type        = string
  description = "Container image"
}

variable "aws_region" { default = "us-east-1" }
variable "project" { default = "otms" }
variable "environment" { default = "dev" }

variable "vpc_cidr" { default = "10.10.0.0/16" }
variable "public_subnet_cidr" { default = "10.10.1.0/24" }
variable "private_subnet_cidr" { default = "10.10.2.0/24" }

variable "app_instance_type" { default = "t3.micro" }
variable "scylla_instance_type" { default = "t3.small" }
variable "redis_instance_type" { default = "t3.small" }

variable "app_image" { description="Container image" type=string }


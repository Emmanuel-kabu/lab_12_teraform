output "vpc_id" {
  description = "ID of the VPC."
  value       = aws_vpc.this.id
}

output "vpc_cidr_block" {
  description = "Primary CIDR block of the VPC."
  value       = aws_vpc.this.cidr_block
}

output "public_subnet_ids" {
  description = "Map of public subnet keys to subnet IDs."
  value       = { for k, s in aws_subnet.public : k => s.id }
}

output "private_subnet_ids" {
  description = "Map of private subnet keys to subnet IDs."
  value       = { for k, s in aws_subnet.private : k => s.id }
}

output "private_subnet_ids_by_tier" {
  description = "Private subnet IDs grouped by tier (db, compute) for downstream labs."
  value = {
    for tier in distinct([for v in var.private_subnets : v.tier]) :
    tier => [
      for k, v in var.private_subnets : aws_subnet.private[k].id if v.tier == tier
    ]
  }
}

output "internet_gateway_id" {
  description = "ID of the Internet Gateway."
  value       = aws_internet_gateway.this.id
}

output "nat_gateway_id" {
  description = "ID of the NAT Gateway, or null when disabled."
  value       = var.enable_nat_gateway ? aws_nat_gateway.this[0].id : null
}

output "nat_gateway_public_ip" {
  description = "Elastic IP attached to the NAT Gateway, or null when disabled."
  value       = var.enable_nat_gateway ? aws_eip.nat[0].public_ip : null
}

output "public_route_table_id" {
  description = "ID of the public route table."
  value       = aws_route_table.public.id
}

output "private_route_table_id" {
  description = "ID of the private route table."
  value       = aws_route_table.private.id
}

output "security_group_ids" {
  description = "Map of security group purpose to ID."
  value = {
    public_nat      = aws_security_group.public_nat.id
    private_compute = aws_security_group.private_compute.id
    private_db      = aws_security_group.private_db.id
  }
}

output "vpc_endpoint_ids" {
  description = "Map of VPC endpoint service to endpoint ID."
  value = {
    s3              = aws_vpc_endpoint.s3.id
    dynamodb        = aws_vpc_endpoint.dynamodb.id
    secrets_manager = aws_vpc_endpoint.secrets_manager.id
  }
}

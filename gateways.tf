resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = {
    Name = "${local.name_prefix}-igw"
  }
}

resource "aws_eip" "nat" {
  count = var.enable_nat_gateway ? 1 : 0

  domain = "vpc"

  tags = {
    Name = "${local.name_prefix}-nat-eip"
  }

  # An EIP cannot be associated with a NAT Gateway until the IGW is attached.
  depends_on = [aws_internet_gateway.this]
}

# Pick a deterministic public subnet to host the NAT Gateway. The first key in
# var.public_subnets (sorted) wins so re-applies don't churn the resource.
locals {
  nat_public_subnet_key = var.enable_nat_gateway ? sort(keys(var.public_subnets))[0] : null
}

resource "aws_nat_gateway" "this" {
  count = var.enable_nat_gateway ? 1 : 0

  allocation_id = aws_eip.nat[0].id
  subnet_id     = aws_subnet.public[local.nat_public_subnet_key].id

  tags = {
    Name = "${local.name_prefix}-nat"
  }

  depends_on = [aws_internet_gateway.this]
}

resource "aws_security_group" "public_nat" {
  name        = "${local.name_prefix}-sg-public-nat"
  description = "Public subnet SG. Allows HTTPS inbound for resources fronting the internet."
  vpc_id      = aws_vpc.this.id

  ingress {
    description = "HTTPS from anywhere"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Allow all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${local.name_prefix}-sg-public-nat"
    Tier = "public"
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_security_group" "private_compute" {
  name        = "${local.name_prefix}-sg-private-compute"
  description = "Private compute tier (EC2, Lambda, Glue). Allows intra-tier traffic and ingress from public SG."
  vpc_id      = aws_vpc.this.id

  ingress {
    description = "All traffic from within this SG (intra-tier)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    self        = true
  }

  ingress {
    description     = "All traffic from public SG"
    from_port       = 0
    to_port         = 0
    protocol        = "-1"
    security_groups = [aws_security_group.public_nat.id]
  }

  egress {
    description = "Allow all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${local.name_prefix}-sg-private-compute"
    Tier = "compute"
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_security_group" "private_db" {
  name        = "${local.name_prefix}-sg-private-db"
  description = "Private database tier. Allows MySQL and PostgreSQL only from the compute SG."
  vpc_id      = aws_vpc.this.id

  ingress {
    description     = "MySQL/Aurora from compute SG"
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.private_compute.id]
  }

  ingress {
    description     = "PostgreSQL from compute SG"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.private_compute.id]
  }

  egress {
    description = "Allow all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${local.name_prefix}-sg-private-db"
    Tier = "db"
  }

  lifecycle {
    create_before_destroy = true
  }
}

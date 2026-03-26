data "aws_caller_identity" "current" {
  provider = aws.us_east_1
}

data "aws_ami" "al2023_use1" {
  provider    = aws.us_east_1
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

data "aws_ami" "al2023_aps1" {
  provider    = aws.ap_south_1
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_vpc" "use1" {
  provider             = aws.us_east_1
  cidr_block           = var.use1_vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(var.common_tags, { Name = "${var.project}-vpc-use1" })
}

resource "aws_subnet" "use1_a" {
  provider          = aws.us_east_1
  vpc_id            = aws_vpc.use1.id
  cidr_block        = var.use1_subnet_a_cidr
  availability_zone = "us-east-1a"

  tags = merge(var.common_tags, { Name = "${var.project}-subnet-use1-a" })
}

resource "aws_subnet" "use1_b" {
  provider          = aws.us_east_1
  vpc_id            = aws_vpc.use1.id
  cidr_block        = var.use1_subnet_b_cidr
  availability_zone = "us-east-1b"

  tags = merge(var.common_tags, { Name = "${var.project}-subnet-use1-b" })
}

resource "aws_internet_gateway" "use1" {
  provider = aws.us_east_1
  vpc_id   = aws_vpc.use1.id

  tags = merge(var.common_tags, { Name = "${var.project}-igw-use1" })
}

resource "aws_route_table" "use1" {
  provider = aws.us_east_1
  vpc_id   = aws_vpc.use1.id

  # Route to Internet Gateway (for SSM / management)
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.use1.id
  }

  # Route to ap-south-1 VPC via TGW peering
  route {
    cidr_block         = var.aps1_vpc_cidr
    transit_gateway_id = aws_ec2_transit_gateway.use1.id
  }

  tags = merge(var.common_tags, { Name = "${var.project}-rt-use1" })
}

resource "aws_route_table_association" "use1_a" {
  provider       = aws.us_east_1
  subnet_id      = aws_subnet.use1_a.id
  route_table_id = aws_route_table.use1.id
}

resource "aws_route_table_association" "use1_b" {
  provider       = aws.us_east_1
  subnet_id      = aws_subnet.use1_b.id
  route_table_id = aws_route_table.use1.id
}

# =============================================================================
# AP-SOUTH-1 — VPC & NETWORKING
# =============================================================================

resource "aws_vpc" "aps1" {
  provider             = aws.ap_south_1
  cidr_block           = var.aps1_vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(var.common_tags, { Name = "${var.project}-vpc-aps1" })
}

resource "aws_subnet" "aps1_a" {
  provider          = aws.ap_south_1
  vpc_id            = aws_vpc.aps1.id
  cidr_block        = var.aps1_subnet_a_cidr
  availability_zone = "ap-south-1a"

  tags = merge(var.common_tags, { Name = "${var.project}-subnet-aps1-a" })
}

resource "aws_subnet" "aps1_b" {
  provider          = aws.ap_south_1
  vpc_id            = aws_vpc.aps1.id
  cidr_block        = var.aps1_subnet_b_cidr
  availability_zone = "ap-south-1b"

  tags = merge(var.common_tags, { Name = "${var.project}-subnet-aps1-b" })
}

resource "aws_internet_gateway" "aps1" {
  provider = aws.ap_south_1
  vpc_id   = aws_vpc.aps1.id

  tags = merge(var.common_tags, { Name = "${var.project}-igw-aps1" })
}

resource "aws_route_table" "aps1" {
  provider = aws.ap_south_1
  vpc_id   = aws_vpc.aps1.id

  # Route to Internet Gateway (for SSM / management)
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.aps1.id
  }

  # Route to us-east-1 VPC via TGW peering
  route {
    cidr_block         = var.use1_vpc_cidr
    transit_gateway_id = aws_ec2_transit_gateway.aps1.id
  }

  tags = merge(var.common_tags, { Name = "${var.project}-rt-aps1" })
}

resource "aws_route_table_association" "aps1_a" {
  provider       = aws.ap_south_1
  subnet_id      = aws_subnet.aps1_a.id
  route_table_id = aws_route_table.aps1.id
}

resource "aws_route_table_association" "aps1_b" {
  provider       = aws.ap_south_1
  subnet_id      = aws_subnet.aps1_b.id
  route_table_id = aws_route_table.aps1.id
}

# =============================================================================
# TRANSIT GATEWAYS
# =============================================================================

resource "aws_ec2_transit_gateway" "use1" {
  provider                        = aws.us_east_1
  description                     = "${var.project} Transit Gateway — us-east-1"
  amazon_side_asn                 = 64512
  auto_accept_shared_attachments  = "disable"
  default_route_table_association = "enable"
  default_route_table_propagation = "enable"
  dns_support                     = "enable"
  multicast_support               = "disable"
  vpn_ecmp_support                = "enable"

  tags = merge(var.common_tags, { Name = "${var.project}-tgw-use1" })
}

resource "aws_ec2_transit_gateway" "aps1" {
  provider                        = aws.ap_south_1
  description                     = "${var.project} Transit Gateway — ap-south-1"
  amazon_side_asn                 = 64513   # Must differ from us-east-1 ASN
  auto_accept_shared_attachments  = "disable"
  default_route_table_association = "enable"
  default_route_table_propagation = "enable"
  dns_support                     = "enable"
  multicast_support               = "disable"
  vpn_ecmp_support                = "enable"

  tags = merge(var.common_tags, { Name = "${var.project}-tgw-aps1" })
}

# =============================================================================
# TGW VPC ATTACHMENTS
# =============================================================================

resource "aws_ec2_transit_gateway_vpc_attachment" "use1" {
  provider           = aws.us_east_1
  transit_gateway_id = aws_ec2_transit_gateway.use1.id
  vpc_id             = aws_vpc.use1.id
  subnet_ids         = [aws_subnet.use1_a.id, aws_subnet.use1_b.id]

  dns_support                                     = "enable"
  transit_gateway_default_route_table_association = true
  transit_gateway_default_route_table_propagation = true

  tags = merge(var.common_tags, { Name = "${var.project}-tgw-vpc-attach-use1" })
}

resource "aws_ec2_transit_gateway_vpc_attachment" "aps1" {
  provider           = aws.ap_south_1
  transit_gateway_id = aws_ec2_transit_gateway.aps1.id
  vpc_id             = aws_vpc.aps1.id
  subnet_ids         = [aws_subnet.aps1_a.id, aws_subnet.aps1_b.id]

  dns_support                                     = "enable"
  transit_gateway_default_route_table_association = true
  transit_gateway_default_route_table_propagation = true

  tags = merge(var.common_tags, { Name = "${var.project}-tgw-vpc-attach-aps1" })
}

# =============================================================================
# TGW PEERING ATTACHMENT
# Initiated from us-east-1 → accepted in ap-south-1
# =============================================================================

resource "aws_ec2_transit_gateway_peering_attachment" "use1_to_aps1" {
  provider = aws.us_east_1

  transit_gateway_id      = aws_ec2_transit_gateway.use1.id
  peer_transit_gateway_id = aws_ec2_transit_gateway.aps1.id
  peer_account_id         = data.aws_caller_identity.current.account_id
  peer_region             = "ap-south-1"

  tags = merge(var.common_tags, { Name = "${var.project}-tgw-peer-use1-to-aps1" })
}

# Accept the peering request on the ap-south-1 side
resource "aws_ec2_transit_gateway_peering_attachment_accepter" "aps1" {
  provider                        = aws.ap_south_1
  transit_gateway_attachment_id   = aws_ec2_transit_gateway_peering_attachment.use1_to_aps1.id

  tags = merge(var.common_tags, { Name = "${var.project}-tgw-peer-accepter-aps1" })
}

# =============================================================================
# TGW ROUTE TABLES — static routes via peering
# =============================================================================

# us-east-1 TGW default route table: route aps1 CIDR via peering attachment
resource "aws_ec2_transit_gateway_route" "use1_to_aps1" {
  provider                       = aws.us_east_1
  transit_gateway_route_table_id = aws_ec2_transit_gateway.use1.association_default_route_table_id
  destination_cidr_block         = var.aps1_vpc_cidr
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_peering_attachment.use1_to_aps1.id

  depends_on = [aws_ec2_transit_gateway_peering_attachment_accepter.aps1]
}

# ap-south-1 TGW default route table: route use1 CIDR via peering attachment
resource "aws_ec2_transit_gateway_route" "aps1_to_use1" {
  provider                       = aws.ap_south_1
  transit_gateway_route_table_id = aws_ec2_transit_gateway.aps1.association_default_route_table_id
  destination_cidr_block         = var.use1_vpc_cidr
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_peering_attachment.use1_to_aps1.id

  depends_on = [aws_ec2_transit_gateway_peering_attachment_accepter.aps1]
}

# =============================================================================
# SECURITY GROUPS
# =============================================================================

# --- us-east-1 ---

module "use1_instances" {
  source = "./modules/security-groups"
  vpc_id = module.vpc1.vpc_id
  name   = "${var.project}-sg-instances-use1"
  ingress_rules = [
    {
      from_port       = 0
      to_port         = 0
      protocol        = "tcp"
      self            = "false"
      cidr_blocks     = [var.aps1_vpc_cidr]
      security_groups = []
      description     = "All traffic from ap-south-1 VPC"
    },
    {
      from_port       = 443
      to_port         = 443
      protocol        = "tcp"
      self            = "false"
      cidr_blocks     = ["0.0.0.0/0"]
      security_groups = []
      description     = "HTTPS for SSM"
    }
  ]
  egress_rules = [
    {
      from_port   = 0
      to_port     = 0
      protocol    = "-1"
      cidr_blocks = ["0.0.0.0/0"]
    }
  ]
  tags = merge(var.common_tags, { Name = "${var.project}-sg-instances-use1" })
}

# resource "aws_security_group" "use1_instances" {
#   provider    = aws.us_east_1
#   name        = "${var.project}-sg-instances-use1"
#   description = "Allow inbound from ap-south-1 VPC and SSM; all egress"
#   vpc_id      = aws_vpc.use1.id

#   # Allow all traffic from ap-south-1 VPC (ICMP + TCP)
#   ingress {
#     description = "All traffic from ap-south-1 VPC"
#     from_port   = 0
#     to_port     = 0
#     protocol    = "-1"
#     cidr_blocks = [var.aps1_vpc_cidr]
#   }

#   # Allow HTTPS inbound (needed for SSM endpoint)
#   ingress {
#     description = "HTTPS for SSM"
#     from_port   = 443
#     to_port     = 443
#     protocol    = "tcp"
#     cidr_blocks = ["0.0.0.0/0"]
#   }

#   egress {
#     description = "Allow all outbound"
#     from_port   = 0
#     to_port     = 0
#     protocol    = "-1"
#     cidr_blocks = ["0.0.0.0/0"]
#   }

#   tags = merge(var.common_tags, { Name = "${var.project}-sg-instances-use1" })
# }

module "aps1_instances" {
  source = "./modules/security-groups"
  vpc_id = module.vpc1.vpc_id
  name   = "${var.project}-sg-instances-aps1"
  ingress_rules = [
    {
      from_port       = 0
      to_port         = 0
      protocol        = "tcp"
      self            = "false"
      cidr_blocks     = [var.aps1_vpc_cidr]
      security_groups = []
      description     = "All traffic from us-east-1 VPC"
    },
    {
      from_port       = 443
      to_port         = 443
      protocol        = "tcp"
      self            = "false"
      cidr_blocks     = ["0.0.0.0/0"]
      security_groups = []
      description     = "HTTPS for SSM"
    }
  ]
  egress_rules = [
    {
      from_port   = 0
      to_port     = 0
      protocol    = "-1"
      cidr_blocks = ["0.0.0.0/0"]
    }
  ]
  tags = merge(var.common_tags, { Name = "${var.project}-sg-instances-aps1" })
}

# --- ap-south-1 ---
# resource "aws_security_group" "aps1_instances" {
#   provider    = aws.ap_south_1
#   name        = "${var.project}-sg-instances-aps1"
#   description = "Allow inbound from us-east-1 VPC and SSM; all egress"
#   vpc_id      = aws_vpc.aps1.id

#   # Allow all traffic from us-east-1 VPC (ICMP + TCP)
#   ingress {
#     description = "All traffic from us-east-1 VPC"
#     from_port   = 0
#     to_port     = 0
#     protocol    = "-1"
#     cidr_blocks = [var.use1_vpc_cidr]
#   }

#   # Allow HTTPS inbound (needed for SSM endpoint)
#   ingress {
#     description = "HTTPS for SSM"
#     from_port   = 443
#     to_port     = 443
#     protocol    = "tcp"
#     cidr_blocks = ["0.0.0.0/0"]
#   }

#   egress {
#     description = "Allow all outbound"
#     from_port   = 0
#     to_port     = 0
#     protocol    = "-1"
#     cidr_blocks = ["0.0.0.0/0"]
#   }

#   tags = merge(var.common_tags, { Name = "${var.project}-sg-instances-aps1" })
# }

# =============================================================================
# IAM ROLE FOR SSM SESSION MANAGER (no bastion / no key pair needed)
# =============================================================================

data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "ssm_role" {
  name               = "${var.project}-ec2-ssm-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json

  tags = var.common_tags
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.ssm_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "ssm" {
  name = "${var.project}-ec2-ssm-profile"
  role = aws_iam_role.ssm_role.name
}

# =============================================================================
# EC2 INSTANCES — us-east-1  (instance-a in subnet-a, instance-b in subnet-b)
# =============================================================================
module "use1_a" {
  source                      = "./modules/ec2"
  ami                         = data.aws_ami.al2023_use1.id
  instance_type               = var.instance_type
  associate_public_ip_address = true
  #availability_zone           = var.azs[0].id
  key_name        = data.aws_key_pair.key_pair.key_name
  subnet_id       = module.vpc1.public_subnets[0]
  instance_profile   = aws_iam_instance_profile.ssm.name
  security_groups = [module.vpc1_sg.id]
  user_data       = <<-EOF
    #!/bin/bash
    dnf install -y amazon-ssm-agent
    systemctl enable amazon-ssm-agent
    systemctl start amazon-ssm-agent
  EOF
  name            = "${var.project}-instance-use1-a"
  tags = merge(var.common_tags, {
    Name   = "${var.project}-instance-use1-a"
    Region = "us-east-1"
  })
}

# resource "aws_instance" "use1_a" {
#   provider               = aws.us_east_1
#   ami                    = data.aws_ami.al2023_use1.id
#   instance_type          = var.instance_type
#   subnet_id              = aws_subnet.use1_a.id
#   vpc_security_group_ids = [aws_security_group.use1_instances.id]
#   iam_instance_profile   = aws_iam_instance_profile.ssm.name

#   # Public IP required so SSM agent can reach AWS endpoints without a NAT GW
#   associate_public_ip_address = true

#   user_data = <<-EOF
#     #!/bin/bash
#     dnf install -y amazon-ssm-agent
#     systemctl enable amazon-ssm-agent
#     systemctl start amazon-ssm-agent
#   EOF

#   tags = merge(var.common_tags, {
#     Name   = "${var.project}-instance-use1-a"
#     Region = "us-east-1"
#   })
# }

module "use1_b" {
  source                      = "./modules/ec2"
  ami                         = data.aws_ami.al2023_use1.id
  instance_type               = var.instance_type
  associate_public_ip_address = true
  #availability_zone           = var.azs[0].id
  key_name        = data.aws_key_pair.key_pair.key_name
  subnet_id       = module.vpc1.public_subnets[0]
  instance_profile   = aws_iam_instance_profile.ssm.name
  security_groups = [module.vpc1_sg.id]
  user_data       = <<-EOF
    #!/bin/bash
    dnf install -y amazon-ssm-agent
    systemctl enable amazon-ssm-agent
    systemctl start amazon-ssm-agent
  EOF
  name            = "${var.project}-instance-use1-b"
  tags = merge(var.common_tags, {
    Name   = "${var.project}-instance-use1-b"
    Region = "us-east-1"
  })
}

# resource "aws_instance" "use1_b" {
#   provider               = aws.us_east_1
#   ami                    = data.aws_ami.al2023_use1.id
#   instance_type          = var.instance_type
#   subnet_id              = aws_subnet.use1_b.id
#   vpc_security_group_ids = [aws_security_group.use1_instances.id]
#   iam_instance_profile   = aws_iam_instance_profile.ssm.name

#   associate_public_ip_address = true

#   user_data = <<-EOF
#     #!/bin/bash
#     dnf install -y amazon-ssm-agent
#     systemctl enable amazon-ssm-agent
#     systemctl start amazon-ssm-agent
#   EOF

#   tags = merge(var.common_tags, {
#     Name   = "${var.project}-instance-use1-b"
#     Region = "us-east-1"
#   })
# }

# =============================================================================
# EC2 INSTANCES — ap-south-1
# =============================================================================
module "aps1_a" {
  source                      = "./modules/ec2"
  ami                         = data.aws_ami.al2023_aps1.id
  instance_type               = var.instance_type
  associate_public_ip_address = true
  #availability_zone           = var.azs[0].id
  key_name        = data.aws_key_pair.key_pair.key_name
  instance_profile   = aws_iam_instance_profile.ssm.name
  subnet_id       = module.vpc1.public_subnets[0]
  security_groups = [module.vpc1_sg.id]
  user_data       = <<-EOF
    #!/bin/bash
    dnf install -y amazon-ssm-agent
    systemctl enable amazon-ssm-agent
    systemctl start amazon-ssm-agent
  EOF
  name            = "${var.project}-instance-aps1-a"
  tags = merge(var.common_tags, {
    Name   = "${var.project}-instance-aps1-a"
    Region = "ap-south-1"
  })
}


# resource "aws_instance" "aps1_a" {
#   provider               = aws.ap_south_1
#   ami                    = data.aws_ami.al2023_aps1.id
#   instance_type          = var.instance_type
#   subnet_id              = aws_subnet.aps1_a.id
#   vpc_security_group_ids = [aws_security_group.aps1_instances.id]
#   iam_instance_profile   = aws_iam_instance_profile.ssm.name

#   associate_public_ip_address = true

#   user_data = <<-EOF
#     #!/bin/bash
#     dnf install -y amazon-ssm-agent
#     systemctl enable amazon-ssm-agent
#     systemctl start amazon-ssm-agent
#   EOF

#   tags = merge(var.common_tags, {
#     Name   = "${var.project}-instance-aps1-a"
#     Region = "ap-south-1"
#   })
# }

module "aps1_b" {
  source                      = "./modules/ec2"
  ami                         = data.aws_ami.al2023_aps1.id
  instance_type               = var.instance_type
  associate_public_ip_address = true
  #availability_zone           = var.azs[0].id
  key_name        = data.aws_key_pair.key_pair.key_name
  subnet_id       = module.vpc1.public_subnets[0]
  instance_profile   = aws_iam_instance_profile.ssm.name
  security_groups = [module.vpc1_sg.id]
  user_data       = <<-EOF
    #!/bin/bash
    dnf install -y amazon-ssm-agent
    systemctl enable amazon-ssm-agent
    systemctl start amazon-ssm-agent
  EOF
  name            = "${var.project}-instance-aps1-b"
  tags = merge(var.common_tags, {
    Name   = "${var.project}-instance-aps1-b"
    Region = "ap-south-1"
  })
}

# resource "aws_instance" "aps1_b" {
#   provider               = aws.ap_south_1
#   ami                    = data.aws_ami.al2023_aps1.id
#   instance_type          = var.instance_type
#   subnet_id              = aws_subnet.aps1_b.id
#   vpc_security_group_ids = [aws_security_group.aps1_instances.id]
#   iam_instance_profile   = aws_iam_instance_profile.ssm.name

#   associate_public_ip_address = true

#   user_data = <<-EOF
#     #!/bin/bash
#     dnf install -y amazon-ssm-agent
#     systemctl enable amazon-ssm-agent
#     systemctl start amazon-ssm-agent
#   EOF

#   tags = merge(var.common_tags, {
#     Name   = "${var.project}-instance-aps1-b"
#     Region = "ap-south-1"
#   })
# }
# --- Transit Gateways ---
output "tgw_id_us_east_1" {
  description = "Transit Gateway ID in us-east-1."
  value       = aws_ec2_transit_gateway.use1.id
}

output "tgw_id_ap_south_1" {
  description = "Transit Gateway ID in ap-south-1."
  value       = aws_ec2_transit_gateway.aps1.id
}

output "tgw_peering_attachment_id" {
  description = "TGW peering attachment ID (initiated from us-east-1)."
  value       = aws_ec2_transit_gateway_peering_attachment.use1_to_aps1.id
}

output "tgw_peering_attachment_state" {
  description = "State of the TGW peering attachment."
  value       = aws_ec2_transit_gateway_peering_attachment.use1_to_aps1.state
}

# --- VPCs ---
output "vpc_id_us_east_1" {
  description = "VPC ID in us-east-1."
  value       = aws_vpc.use1.id
}

output "vpc_id_ap_south_1" {
  description = "VPC ID in ap-south-1."
  value       = aws_vpc.aps1.id
}

# --- EC2 Instances: us-east-1 ---
output "instance_use1_a_id" {
  description = "Instance ID — us-east-1 / AZ-a."
  value       = aws_instance.use1_a.id
}

output "instance_use1_a_private_ip" {
  description = "Private IP — us-east-1 / AZ-a."
  value       = aws_instance.use1_a.private_ip
}

output "instance_use1_b_id" {
  description = "Instance ID — us-east-1 / AZ-b."
  value       = aws_instance.use1_b.id
}

output "instance_use1_b_private_ip" {
  description = "Private IP — us-east-1 / AZ-b."
  value       = aws_instance.use1_b.private_ip
}

# --- EC2 Instances: ap-south-1 ---
output "instance_aps1_a_id" {
  description = "Instance ID — ap-south-1 / AZ-a."
  value       = aws_instance.aps1_a.id
}

output "instance_aps1_a_private_ip" {
  description = "Private IP — ap-south-1 / AZ-a."
  value       = aws_instance.aps1_a.private_ip
}

output "instance_aps1_b_id" {
  description = "Instance ID — ap-south-1 / AZ-b."
  value       = aws_instance.aps1_b.id
}

output "instance_aps1_b_private_ip" {
  description = "Private IP — ap-south-1 / AZ-b."
  value       = aws_instance.aps1_b.private_ip
}

# --- SSM Session Manager commands ---
output "ssm_connect_use1_a" {
  description = "SSM command to connect to instance-use1-a."
  value       = "aws ssm start-session --target ${aws_instance.use1_a.id} --region us-east-1"
}

output "ssm_connect_aps1_a" {
  description = "SSM command to connect to instance-aps1-a."
  value       = "aws ssm start-session --target ${aws_instance.aps1_a.id} --region ap-south-1"
}

output "ping_test_hint" {
  description = "Quick cross-region connectivity test hint."
  value       = "From use1-a: ping ${aws_instance.aps1_a.private_ip}  |  From aps1-a: ping ${aws_instance.use1_a.private_ip}"
}
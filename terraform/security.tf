
# 1. Application Load Balancer Security Group

resource "aws_security_group" "alb_sg" {
  name        = "AWS_Project-alb-sg"
  description = "Allow HTTP traffic to the Application Load Balancer"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "Allow HTTP from the internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Allow outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "AWS_Project-alb-sg"
  }
}


# 2. Bastion Host Security Group

resource "aws_security_group" "bastion_sg" {
  name        = "AWS_Project-bastion-sg"
  description = "Allow SSH only from administrator public IP"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "SSH from administrator"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["${local.admin_ip}/32"]
  }

  egress {
    description = "Allow outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "AWS_Project-bastion-sg"
  }
}


# 3. Private EC2 Security Group

resource "aws_security_group" "ec2_sg" {
  name        = "AWS_Project-ec2-sg"
  description = "Allow application traffic from ALB and SSH from Bastion"
  vpc_id      = aws_vpc.main.id

  # Application traffic from ALB
  ingress {
    description     = "Streamlit application traffic from ALB"
    from_port       = 8503
    to_port         = 8503
    protocol        = "tcp"
    security_groups = [aws_security_group.alb_sg.id]
  }

  # SSH access from Bastion only
  ingress {
    description     = "SSH from Bastion"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.bastion_sg.id]
  }

  egress {
    description = "Allow outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "AWS_Project-ec2-sg"
  }
}

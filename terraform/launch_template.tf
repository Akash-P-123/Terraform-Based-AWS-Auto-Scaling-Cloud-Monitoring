
# Latest Ubuntu 24.04 LTS AMI
data "aws_ami" "app_ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }
}

# Application Launch Template
resource "aws_launch_template" "app" {
  name_prefix   = "AWS-Project-App-"
  image_id      = data.aws_ami.app_ubuntu.id
  instance_type = var.app_instance_type
  key_name      = var.key_pair_name

  vpc_security_group_ids = [
    aws_security_group.ec2_sg.id
  ]


  # Detailed EC2 monitoring disabled to reduce costs
  monitoring {
    enabled = false
  }

  # Root EBS volume
  block_device_mappings {
    device_name = "/dev/sda1"

    ebs {
      volume_size           = 12
      volume_type           = "gp3"
      delete_on_termination = true
    }
  }

  # Install Docker and deploy the application
  user_data = base64encode(<<-EOF
    #!/bin/bash
    set -eux

    # Update Ubuntu packages
    apt-get update -y

    # Install Docker
    apt-get install -y docker.io

    # Enable and start Docker
    systemctl enable docker
    systemctl start docker

    # Add Ubuntu user to Docker group
    usermod -aG docker ubuntu

    # Pull public Docker Hub image
    docker pull akash19p/5g-mimo-beam-forming:latest

    # Start application container
    docker run -d \
      --name 5g-mimo \
      --restart unless-stopped \
      -p 8503:8503 \
      akash19p/5g-mimo-beam-forming:latest

  EOF
  )

  # EC2 instance tags
  tag_specifications {
    resource_type = "instance"

    tags = {
      Name        = "AWS_Project-App-Instance"
      Environment = "Learning"
      Role        = "Application"
    }
  }

  # EBS volume tags
  tag_specifications {
    resource_type = "volume"

    tags = {
      Name = "AWS_Project-App-Volume"
    }
  }

  tags = {
    Name = "AWS_Project-Launch-Template"
  }
}

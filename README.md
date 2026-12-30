# AWS Multi-AZ Auto Scaling Infrastructure for 5G MIMO Beamforming

**Infrastructure as Code** | **AWS** | **Terraform** | **Docker** | **EC2** | **Auto Scaling** | **CloudWatch**

A scalable AWS infrastructure for deploying a Dockerized 5G MIMO Beamforming application using Terraform.

This project provisions a Multi-AZ network, an internet-facing Application Load Balancer, private EC2 instances, automated scaling, Bastion-based SSH administration, and CloudWatch monitoring.

## Architecture

```mermaid
flowchart TB
    Users(("External Users"))
    Admin(("DevOps Administrator"))
    Internet(("Internet"))

    subgraph AWS["AWS Cloud - ap-south-2 (Hyderabad)"]
        subgraph VPC["VPC - 10.0.0.0/16"]

            IGW["Internet Gateway"]

            ALB["Internet-facing Application Load Balancer<br/>HTTP : 80"]

            subgraph AZ1["Availability Zone 1"]
                subgraph PUB1["Public Subnet 1 - 10.0.1.0/24"]
                    Bastion["Bastion Host<br/>Ubuntu 24.04<br/>SSH : 22"]
                    NAT["NAT Gateway"]
                end

                subgraph PRIV1["Private Subnet 1 - 10.0.10.0/24"]
                    EC2A["Private EC2 Instance<br/>Dockerized Streamlit Application"]
                end
            end

            subgraph AZ2["Availability Zone 2"]
                subgraph PUB2["Public Subnet 2 - 10.0.2.0/24"]
                    ALBSubnet2["ALB Availability Zone Placement"]
                end

                subgraph PRIV2["Private Subnet 2 - 10.0.11.0/24"]
                    EC2B["Private EC2 Instance<br/>Dockerized Streamlit Application"]
                end
            end
        end

        LT["EC2 Launch Template<br/>AMI, Instance Type, Docker User Data"]

        ASG["EC2 Auto Scaling Group<br/>Min: 2 | Desired: 2 | Max: 3"]

        CPU["CPU Target Tracking<br/>Target: 50%"]

        Requests["ALB Request Target Tracking<br/>1000 Requests / Target / Minute"]

        CW["Amazon CloudWatch<br/>Metrics and Monitoring"]

        Alarm["CloudWatch Alarms"]

        SNS["Amazon SNS<br/>Email Notifications"]
    end

    Users -->|HTTP| IGW
    IGW --> ALB

    ALB -->|HTTP : 8503| EC2A
    ALB -->|HTTP : 8503| EC2B

    Admin -->|SSH : 22| Bastion
    Bastion -.->|Private SSH| EC2A
    Bastion -.->|Private SSH| EC2B

    EC2A -->|Outbound Internet| NAT
    EC2B -->|Outbound Internet| NAT
    NAT --> IGW
    IGW --> Internet

    LT -->|Instance Configuration| ASG
    ASG -.->|Manages| EC2A
    ASG -.->|Manages| EC2B

    CPU --> ASG
    Requests --> ASG

    EC2A -.->|Metrics| CW
    EC2B -.->|Metrics| CW

    CW --> Alarm
    Alarm --> SNS
```

## AWS Services and Components

| AWS Service | Purpose |
|---|---|
| Amazon VPC | Isolated network environment |
| Availability Zones | Multi-AZ infrastructure deployment |
| Public Subnets | Host public-facing infrastructure |
| Private Subnets | Host application EC2 instances |
| Internet Gateway | Internet connectivity for public resources |
| NAT Gateway | Outbound internet access for private instances |
| Application Load Balancer | Distributes incoming application traffic |
| Amazon EC2 | Hosts the Dockerized application |
| Launch Template | Defines EC2 instance configuration |
| Auto Scaling Group | Maintains and scales application instances |
| Amazon CloudWatch | Infrastructure monitoring and alarms |
| Amazon SNS | Email notifications |
| Terraform | Infrastructure provisioning and management |

## Network Architecture

**AWS Region:** Asia Pacific (Hyderabad) – `ap-south-2`

**VPC CIDR:** `10.0.0.0/16`

The VPC is distributed across two Availability Zones with two public subnets and two private subnets.

| Subnet | CIDR | Purpose |
|---|---|---|
| Public AZ 1 | `10.0.1.0/24` | ALB, Bastion, NAT Gateway |
| Public AZ 2 | `10.0.2.0/24` | ALB |
| Private AZ 1 | `10.0.10.0/24` | Application EC2 |
| Private AZ 2 | `10.0.11.0/24` | Application EC2 |

### NAT Gateway Design

One NAT Gateway is shared by both private subnets to reduce infrastructure costs.

Both private subnet route tables direct outbound internet traffic through this NAT Gateway.

**Availability trade-off:** The NAT Gateway is located in Availability Zone 1. If the NAT Gateway or its Availability Zone becomes unavailable, outbound internet connectivity from both private subnets can be interrupted.

## Application Deployment

The infrastructure deploys the existing Docker Hub image:

`akash19p/5g-mimo-beam-forming:latest`

The EC2 Launch Template automates application deployment using user data.

Deployment process:

1. Launch an Ubuntu 24.04 EC2 instance.
2. Install Docker.
3. Enable and start the Docker service.
4. Pull the application image from Docker Hub.
5. Start the application container.
6. Register the instance with the Application Load Balancer target group.

Application instances:
- Run inside private subnets.
- Do not have public IP addresses.
- Receive incoming application traffic through the ALB.
- Are managed by the Auto Scaling Group.

## Application Load Balancer

An internet-facing Application Load Balancer distributes incoming HTTP traffic across healthy application instances.

| Configuration | Value |
|---|---|
| Scheme | Internet-facing |
| Listener | HTTP : 80 |
| Target group port | 8503 |
| Health check path | `/` |
| Target type | Instance |
| Network placement | Both public subnets |

The ALB performs health checks and routes requests to healthy application targets.

## Auto Scaling Configuration

The Auto Scaling Group maintains application availability and adjusts capacity based on workload.

| Configuration | Value |
|---|---:|
| Minimum capacity | 2 |
| Desired capacity | 2 |
| Maximum capacity | 3 |
| Instance type | `t3.micro` |
| Monitoring | Basic EC2 monitoring |

### Target Tracking Policies

Two scaling policies are configured:

| Scaling Policy | Target Value |
|---|---:|
| Average CPU utilization | 50% |
| ALB requests per target | 1000 requests/minute |

The policies allow the Auto Scaling Group to adjust the number of EC2 instances based on CPU utilization and incoming application requests.

## Bastion Host Administration

A Bastion Host provides controlled SSH access to application instances in private subnets.

### Security Configuration

- Bastion SSH access is restricted to the administrator's public IP address.
- Private EC2 SSH access is permitted only from the Bastion security group.
- Application traffic is allowed from the ALB security group.
- Application instances do not require public IP addresses.

### SSH Connection

Connect to the Bastion from the administrator's local Linux machine using SSH agent forwarding:

```bash
eval "$(ssh-agent -s)"
ssh-add login-openssh.pem
ssh -A -i login-openssh.pem ubuntu@<BASTION_PUBLIC_IP>
```

Connect from Bastion to a private application instance:

```bash
ssh ubuntu@<PRIVATE_EC2_IP>
```

The private key remains on the administrator's local machine and is not copied to Bastion.

## CloudWatch Monitoring and Alerting

CloudWatch is used to monitor the application infrastructure and load balancer.

**Dashboard:** `AWS-Project-Monitoring`

### Monitored Metrics

- EC2 CPU utilization.
- ALB request count.
- Target response time.
- Healthy target count.
- Unhealthy target count.

### CloudWatch Alarms

| Alarm | Condition |
|---|---|
| CPU Utilization | Above 70% |
| Unhealthy Targets | At least 1 unhealthy target |

Amazon SNS is configured to send email notifications for alarm events.

The email subscription must be confirmed by the recipient.

## Terraform Project Structure

```text
Terraform-Based-AWS-Auto-Scaling-Cloud-Monitoring/
│
├── README.md
│
├── terraform/
│   ├── .gitignore
│   ├── .terraform.lock.hcl
│   ├── alb.tf
│   ├── autoscaling.tf
│   ├── bastion.tf
│   ├── cloudwatch.tf
│   ├── launch_template.tf
│   ├── main.tf
│   ├── outputs.tf
│   ├── providers.tf
│   ├── scaling_policies.tf
│   ├── security.tf
│   ├── variables.tf
│   └── versions.tf
│
└── Other existing repository files
```

## Terraform Deployment Guide

### Prerequisites

- AWS account with appropriate IAM permissions.
- AWS CLI installed and configured.
- Terraform installed.
- Existing EC2 key pair.
- Docker Hub application image.

### 1. Navigate to the Terraform directory

```bash
cd terraform
```

### 2. Initialize Terraform

```bash
terraform init
```

### 3. Format and validate the configuration

```bash
terraform fmt
terraform validate
```

### 4. Configure Terraform variables

Create a local `terraform.tfvars` file:

```hcl
key_pair_name      = "YOUR_KEY_PAIR"
admin_ip           = "YOUR_PUBLIC_IP/32"
notification_email = "YOUR_EMAIL"
```

Configure any additional required variables defined in `variables.tf`.

### 5. Review the infrastructure plan

```bash
terraform plan
```

### 6. Provision AWS infrastructure

```bash
terraform apply
```

Review the proposed changes and confirm when prompted.

### 7. Destroy infrastructure after testing

```bash
terraform destroy
```

This removes the Terraform-managed infrastructure and helps prevent ongoing charges for unused resources.

## Deployment Verification

The infrastructure was successfully deployed and tested in the Hyderabad AWS region.

Verification performed:

- Successfully connected to the Bastion Host through SSH.
- Successfully accessed private application EC2 instances through Bastion.
- Verified application targets reporting healthy in the ALB target group.
- Verified CloudWatch dashboard metrics.
- Observed application request count and target response-time metrics.
- Verified infrastructure cleanup using Terraform destroy.

The infrastructure was destroyed after testing to avoid unnecessary ongoing AWS resource charges.

## Security and Cost Optimisation

### Security

- Private application instances have no public IP addresses.
- SSH access is restricted using security group rules.
- Private key authentication is used for Bastion access.
- Terraform state and local configuration files are excluded from Git.
- AWS credentials, PEM keys and sensitive variables must never be committed.

### Cost Optimisation

- A single NAT Gateway is shared between private subnets.
- Basic EC2 monitoring is used.
- Auto Scaling capacity is limited to a maximum of three instances.
- Infrastructure is destroyed after testing when no longer required.

The single NAT Gateway design reduces cost but introduces an Availability Zone dependency.

## Technologies Used

- **Cloud:** Amazon Web Services (AWS)
- **Infrastructure as Code:** Terraform
- **Compute:** Amazon EC2
- **Networking:** Amazon VPC, Subnets, Internet Gateway, NAT Gateway
- **Load Balancing:** Application Load Balancer
- **Containerisation:** Docker
- **Scaling:** EC2 Auto Scaling
- **Monitoring:** Amazon CloudWatch
- **Notifications:** Amazon SNS
- **Operating System:** Ubuntu Linux
- **Version Control:** Git and GitHub

---

**Project Focus:** Building and managing scalable, monitored, and secure AWS infrastructure using Terraform and cloud-native services.

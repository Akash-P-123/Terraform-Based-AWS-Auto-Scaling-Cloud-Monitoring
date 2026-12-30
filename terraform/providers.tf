
provider "aws" {
  region = var.aws_region
}

data "http" "my_public_ip" {
  url = "https://checkip.amazonaws.com"
}

locals {
  admin_ip = chomp(data.http.my_public_ip.response_body)
}

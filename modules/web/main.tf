resource "aws_security_group" "this" {
  name        = "${var.name_prefix}-web"
  description = "HTTP in, everything out, for the web server"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.name_prefix}-web"
  }
}

# One rule resource per CIDR. Separate rule resources are the current AWS provider
# recommendation over inline ingress/egress blocks on the security group.
resource "aws_vpc_security_group_ingress_rule" "http" {
  for_each = toset(var.allowed_http_cidrs)

  security_group_id = aws_security_group.this.id
  description       = "HTTP"
  cidr_ipv4         = each.value
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80

  tags = {
    Name = "${var.name_prefix}-web-http"
  }
}

resource "aws_vpc_security_group_egress_rule" "all" {
  security_group_id = aws_security_group.this.id
  description       = "All outbound (package installs)"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"

  tags = {
    Name = "${var.name_prefix}-web-egress"
  }
}

resource "aws_instance" "this" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  subnet_id              = var.subnet_id
  vpc_security_group_ids = [aws_security_group.this.id]

  # Changing the page re-creates the instance, so what you see always matches the code.
  user_data_replace_on_change = true
  user_data                   = <<-EOT
    #!/bin/bash
    dnf install -y nginx
    echo "<h1>${var.name_prefix}</h1><p>Deployed with Terraform.</p>" > /usr/share/nginx/html/index.html
    systemctl enable --now nginx
  EOT

  # Require IMDSv2 tokens for the instance metadata service.
  metadata_options {
    http_tokens = "required"
  }

  tags = {
    Name = "${var.name_prefix}-web"
  }

  lifecycle {
    # A new Amazon Linux AMI should not silently replace a running server (lesson 12).
    # Roll it deliberately: terraform apply -replace=module.web.aws_instance.this
    ignore_changes = [ami]

    # Checked after the instance exists: catches a subnet that doesn't hand out public IPs.
    postcondition {
      condition     = self.public_ip != null && self.public_ip != ""
      error_message = "The web server has no public IP. Is subnet ${var.subnet_id} a public subnet (map_public_ip_on_launch)?"
    }
  }
}

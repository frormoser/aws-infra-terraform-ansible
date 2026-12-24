# Latest Amazon Linux 2023, from the parameter that AWS publishes. An image ID
# written here would go stale and only work in one region.
data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

# ---------- Network ----------
# HTTP is the only way in. There is no rule for port 22, and policies/no_ssh.yaml
# stops any change that adds one. Systems Manager needs no way in either: the
# agent on the instance connects out to it.
resource "aws_security_group" "web" {
  name_prefix = "${var.name}-web-"
  description = "HTTP in, HTTPS out. No SSH."
  vpc_id      = var.vpc_id

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_vpc_security_group_ingress_rule" "http" {
  for_each = toset(var.allowed_http_cidrs)

  security_group_id = aws_security_group.web.id
  description       = "HTTP"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = each.value
}

resource "aws_vpc_security_group_egress_rule" "https" {
  security_group_id = aws_security_group.web.id
  description       = "Systems Manager agent and package installs"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = "0.0.0.0/0"
}

# ---------- Identity ----------
resource "aws_iam_role" "instance" {
  name_prefix = "${var.name}-ec2-"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })
}

# The only permissions of the instance: what the Systems Manager agent needs.
resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.instance.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "instance" {
  name_prefix = "${var.name}-ec2-"
  role        = aws_iam_role.instance.name
}

# Ansible logs in with this key, inside a Systems Manager session.
resource "aws_key_pair" "ansible" {
  key_name_prefix = "${var.name}-"
  public_key      = var.ssh_public_key
}

# ---------- Instance ----------
resource "aws_instance" "web" {
  #checkov:skip=CKV_AWS_126:Detailed monitoring is billed, and this instance lives for minutes

  ami                    = data.aws_ssm_parameter.al2023.value
  instance_type          = var.instance_type
  ebs_optimized          = true
  subnet_id              = var.subnet_id
  vpc_security_group_ids = [aws_security_group.web.id]
  iam_instance_profile   = aws_iam_instance_profile.instance.name
  key_name               = aws_key_pair.ansible.key_name

  # The metadata service hands out the credentials of the role. Asking for a
  # token, and not letting it travel past the instance, keeps a bug in the web
  # server from leaking them.
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 8
    encrypted   = true
  }

  tags = {
    Name = "${var.name}-web"
  }
}
